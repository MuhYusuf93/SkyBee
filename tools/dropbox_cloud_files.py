"""Windows Dropbox desktop adapter. Cloud Files queries are metadata-only."""

import ctypes
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import time


class DropboxError(ValueError):
    """A Dropbox prerequisite or verification failed."""


def require(ok, message):
    if not ok:
        raise DropboxError(message)


def discover_roots():
    roots = set()
    for name in ("LOCALAPPDATA", "APPDATA"):
        file = Path(os.environ[name]) / "Dropbox" / "info.json"
        if file.is_file():
            data = json.loads(file.read_text(encoding="utf-8-sig"))
            roots.update(Path(item["path"]).resolve(strict=True) for item in data.values() if item.get("path"))
    return roots


class DropboxDesktop:
    """Use the signed-in Windows sync client without Dropbox credentials."""

    NOT_UNDER_SYNC_ROOT = 0x80070186
    CLOUD_TAG = 0x9000001A
    SHELL_ACTION = r"""
$ErrorActionPreference = 'Stop'
$path = Get-Item -LiteralPath $env:SKYBEE_DROPBOX_ACTION_PATH
$shell = New-Object -ComObject Shell.Application
$folder = $shell.NameSpace($path.DirectoryName)
$item = $folder.ParseName($path.Name)
$verbs = @($item.Verbs() | Where-Object { $_.Name.Replace('&','').Trim() -eq 'Make online-only' })
if ($verbs.Count -ne 1) { throw 'Dropbox Make online-only action is unavailable or ambiguous' }
$verbs[0].DoIt()
"""

    def __init__(self, ntfs, root, timeout, pilot_paths=()):
        self.ntfs = ntfs
        self.root = Path(root).resolve(strict=True)
        self.timeout = timeout
        self.pilot_paths = set(pilot_paths)
        require(self.root in discover_roots(), "The selected directory is not a configured Dropbox root")
        dll = ctypes.WinDLL("cldapi")
        self.root_info = ntfs.api(dll, "CfGetSyncRootInfoByPath",
                                  [ntfs.W.LPCWSTR, ctypes.c_int, ctypes.c_void_p, ntfs.W.DWORD, ctypes.c_void_p], ctypes.c_long)
        self.placeholder_info = ntfs.api(dll, "CfGetPlaceholderInfo",
                                         [ntfs.W.HANDLE, ctypes.c_int, ctypes.c_void_p, ntfs.W.DWORD, ctypes.c_void_p], ctypes.c_long)
        self.root_id = self.sync_root(self.root)
        require(self.root_id is not None, "Dropbox has no registered Cloud Files sync root")

    def sync_root(self, path):
        buffer = ctypes.create_string_buffer(1024)
        code = self.root_info(str(path), 0, buffer, len(buffer), None) & 0xFFFFFFFF
        if code == self.NOT_UNDER_SYNC_ROOT:
            return None
        require(code == 0, f"Cannot establish sync-root containment (0x{code:08x})")
        return struct.unpack_from("<Q", buffer)[0]

    def outside_sync(self, path):
        path = self.ntfs.safe_path(path)
        require(not any(path.is_relative_to(root) for root in discover_roots()), "Path is inside a Dropbox root")
        for name in ("OneDrive", "OneDriveCommercial", "OneDriveConsumer"):
            if os.environ.get(name):
                require(not path.is_relative_to(Path(os.environ[name]).resolve()), "Path is inside OneDrive")
        require(self.sync_root(path.parent) is None, "Path is inside a Windows Cloud Files sync root")
        return path

    def scoped_path(self, path, *, create_parents=False):
        path = Path(path)
        require(path.is_absolute() and path.is_relative_to(self.root) and ".." not in path.parts,
                "Dropbox target is outside the configured root")
        relative = path.relative_to(self.root)
        allowed = (len(relative.parts) >= 3 and relative.parts[:2] == ("SkyBee", "APK-Archive")
                   or relative.as_posix() in self.pilot_paths)
        require(allowed, "Dropbox target is outside the SkyBee archive and B01 pilot allowlist")
        require(path.suffix == ".apk" and all(not re.search(r'[\\:<>"|?*\x00-\x1f]', part)
                and not part.endswith((" ", ".")) for part in relative.parts), "Unsafe Dropbox APK path")
        cursor = self.root
        for part in relative.parts[:-1]:
            cursor /= part
            if create_parents and not os.path.lexists(cursor):
                cursor.mkdir(exist_ok=True)
            info = cursor.lstat()
            require(cursor.is_dir() and (not info.st_file_attributes & 0x400
                    or info.st_reparse_tag & 0xFFFF0FFF == self.CLOUD_TAG), "Unsafe Dropbox directory reparse point")
            require(self.sync_root(cursor) == self.root_id, "Dropbox path crosses a sync-root boundary")
        if os.path.lexists(path):
            info = path.lstat()
            require(not info.st_file_attributes & 0x10 and (not info.st_file_attributes & 0x400
                    or info.st_reparse_tag & 0xFFFF0FFF == self.CLOUD_TAG), "Unsafe Dropbox object type")
        return path

    def metadata(self, path):
        path = self.scoped_path(path)
        label = path.lstat()
        buffer = ctypes.create_string_buffer(16384)
        with self.ntfs.handle(path) as handle:
            standard = self.ntfs.Standard()
            self.ntfs.check(self.ntfs.INFO_EX(handle, 1, ctypes.byref(standard), ctypes.sizeof(standard)))
            code = self.placeholder_info(handle, 1, buffer, len(buffer), None) & 0xFFFFFFFF
        base = dict(size=standard.size, allocated=standard.allocated, attrs=label.st_file_attributes,
                    links=standard.links, modified=label.st_mtime_ns, status=f"0x{code:08x}", synced=False)
        if code:
            return base
        disk, validated, modified, _, pin, sync, file_id, sync_root, identity_size = struct.unpack_from("<qqqqIIQQI", buffer)
        require(sync_root == self.root_id and standard.links == 1, "Dropbox placeholder identity or link count is unsafe")
        offset = struct.calcsize("<qqqqIIQQI")
        require(0 < identity_size <= len(buffer) - offset, "Dropbox placeholder has no usable provider identity")
        provider_id = hashlib.sha256(buffer[offset:offset + identity_size]).hexdigest()
        return dict(base, dataOnDisk=disk, validatedBytes=validated, modifiedBytes=modified,
                    pinState=pin, synced=sync == 1 and modified == 0,
                    identity=f"{sync_root:016x}:{provider_id}", ntfsIdentity=f"{file_id:016x}")

    @staticmethod
    def online_only(metadata):
        return (metadata.get("synced") and metadata.get("pinState") == 2 and metadata.get("dataOnDisk") == 0
                and metadata["allocated"] == 0 and metadata["attrs"] & 0x400000 != 0)

    def wait(self, path, predicate, message):
        deadline = time.monotonic() + self.timeout
        while True:
            try:
                state = self.metadata(path)
            except OSError as error:
                if getattr(error, "winerror", None) not in {2, 3, 32, 33}:
                    raise
                # Dropbox can replace the placeholder as it changes hydration state.
                # A missing path during that short window is still pending.
                state = dict(winerror=error.winerror)
            else:
                if predicate(state):
                    return state
            if time.monotonic() >= deadline:
                raise DropboxError(f"{message}: {state}")
            time.sleep(1)

    def wait_synced(self, path, size):
        return self.wait(path, lambda state: state["synced"] and state["size"] == size,
                         "Dropbox upload or Cloud Files in-sync status did not settle")

    def dehydrate(self, path, size, *, publishing=False):
        before = self.wait_synced(path, size)
        if not self.online_only(before):
            subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", self.SHELL_ACTION],
                           env=dict(os.environ, SKYBEE_DROPBOX_ACTION_PATH=str(path)), check=True, timeout=self.timeout)
        return self.wait(path, lambda state: self.online_only(state) and state["size"] == size
                         and (publishing or state["identity"] == before["identity"]),
                         "Dropbox Make online-only did not free the payload")

    def verify_download(self, path, sha, size):
        before = self.wait_synced(path, size)
        if before.get("dataOnDisk", 0) < size:
            require(shutil.disk_usage(path.parent).free >= size + 512 * 1024 * 1024,
                    "Insufficient free space for this Dropbox hydration")
        output = subprocess.check_output([sys.executable, "-B", "-c",
            "import hashlib,sys; f=open(sys.argv[1],'rb'); print(hashlib.file_digest(f,'sha256').hexdigest())",
            str(path)], text=True, timeout=self.timeout).strip()
        after = self.wait_synced(path, size)
        require(output == sha and before["identity"] == after["identity"]
                and before["modified"] == after["modified"] and after.get("dataOnDisk", 0) >= size,
                "Dropbox download failed SHA-256, length, completeness or identity verification")
        return after

    def round_trip(self, path, sha, size):
        synced = self.wait_synced(path, size)
        # The initial publish can switch Dropbox's provisional object identity to its
        # final Cloud Files identity. No source may be released until the final
        # placeholder completes an exact round trip and stays the same object.
        before = self.dehydrate(path, size, publishing=True)
        hydrated = self.verify_download(path, sha, size)
        after = self.dehydrate(path, size)
        require(before["identity"] == hydrated["identity"] == after["identity"],
                "Dropbox object identity changed during round trip")
        return dict(synced=synced, beforeHydrate=before, hydrated=hydrated, final=after,
                    method="cloud-files-in-sync+dropbox-shell+zero-allocation+full-sha256")

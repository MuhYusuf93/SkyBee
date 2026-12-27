"""Relay only fixture pairing and phase markers between LAN test peers."""

import argparse
import ipaddress
import json
from pathlib import Path
import re
import subprocess
import sys
import time

from run_m510_android import FIXTURE, TARGETS, digest, run


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apk', type=Path, required=True)
    parser.add_argument('--sdk', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--nonce', required=True)
    args = parser.parse_args()
    if not re.fullmatch(r'5164[0-9]{8}', args.nonce):
        parser.error('An isolated fixture nonce is required')
    adb_path = args.sdk / 'platform-tools/adb.exe'
    peers = ('dv', 'realme')
    root = f'databases/m5164_peer_{args.nonce}'
    host_address = TARGETS['dv'][0].partition(':')[0]
    assert ipaddress.IPv4Address(host_address).is_private
    candidate = digest(args.apk)

    def adb(peer, *command, data=None, checked=True):
        serial = TARGETS[peer][0]
        result = subprocess.run([str(adb_path), '-s', serial, *command],
                                input=data, capture_output=True, timeout=25)
        if checked and result.returncode:
            raise RuntimeError(f'ADB action failed for {peer}')
        return result

    def publish(peer, name, data=b''):
        if name not in {'role', 'address', 'invite', 'posted', 'checked-out',
                        'catalog-read', 'revoked', 'denied', 'finished'}:
            raise ValueError('Fixture stage name required')
        adb(peer, 'shell', '-T', f"run-as {FIXTURE} sh -c 'umask 077; cat > {root}/{name}'",
            data=data)

    def await_file(peer, name):
        until = time.monotonic() + 150
        while time.monotonic() < until:
            result = adb(peer, 'shell', '-T', 'run-as', FIXTURE, 'cat', f'{root}/{name}',
                         checked=False)
            if result.returncode == 0:
                return result.stdout
            if peer in started:
                capture = adb(peer, 'logcat', '-d', '--pid', started[peer],
                              '-s', 'flutter:I').stdout
                if b'Some tests failed.' in capture:
                    raise AssertionError(f'LAN fixture failed on {peer} before {name}')
            time.sleep(1)
        raise TimeoutError(f'No {name} from {peer}')

    def app_pid(peer):
        return adb(peer, 'shell', 'pidof', FIXTURE, checked=False).stdout.strip()

    # Reuse the in-place install guard for both peers. The host address and
    # one-time invitation never appear in logs or process arguments.
    run(sys.executable, str(Path(__file__).with_name('run_m510_android.py')),
        '--apk', args.apk, '--sdk', args.sdk, '--adb', adb_path, '--output',
        args.output, '--version-code', 79, '--version-name', '0.5.16',
        '--require-inactive-protected', '--retain-candidate', '--install-only', *peers,
        timeout=600)
    started = {}
    prior = {}
    evidence = {'pass': False, 'apkSha256': candidate, 'stages': []}
    try:
        for peer, role in zip(peers, ('host', 'warehouse'), strict=True):
            before = json.loads((args.output / f'{peer}-fixture.json').read_text(encoding='utf-8'))
            assert before['pass'] and before['candidateSha256'] == candidate
            assert before['protectedIdentitiesUnchanged'] and before['priorFixtureFilesMatch']
            prior[peer] = before['beforeFileCount']
            adb(peer, 'shell', 'run-as', FIXTURE, 'mkdir', root)
            publish(peer, 'role', role.encode())
        publish('dv', 'address', host_address.encode())
        for peer in peers:
            adb(peer, 'shell', 'am', 'start', '-W', '--user', '0', '-n',
                f'{FIXTURE}/com.example.kasir_app.IntegrationActivity')
            pid = app_pid(peer)
            assert pid.isdigit(), f'Fixture did not start on {peer}'
            started[peer] = pid.decode()
        invite = await_file('dv', 'invite')
        assert invite.startswith(b'SKYBEE1|') and len(invite) <= 256
        publish('realme', 'invite', invite)
        for sender, receiver, stage in [
            ('realme', 'dv', 'posted'), ('dv', 'realme', 'checked-out'),
            ('realme', 'dv', 'catalog-read'), ('dv', 'realme', 'revoked'),
            ('realme', 'dv', 'denied'),
        ]:
            await_file(sender, stage)
            publish(receiver, stage)
            evidence['stages'].append(stage)
        publish('realme', 'finished')
        for peer, pid in started.items():
            until = time.monotonic() + 30
            while time.monotonic() < until:
                capture = adb(peer, 'logcat', '-d', '--pid', pid, '-s', 'flutter:I').stdout
                if b'Some tests failed.' in capture:
                    raise AssertionError(f'LAN fixture assertion on {peer}')
                if b'M5164_LAN_PEER_RESULT' in capture and b'All tests passed!' in capture:
                    break
                time.sleep(1)
            else:
                raise TimeoutError(f'No LAN result from {peer}')
        evidence['pass'] = True
    finally:
        for peer, pid in started.items():
            try:
                capture = adb(peer, 'logcat', '-d', '--pid', pid, '-s', 'flutter:I').stdout
                lines = [line for line in capture.splitlines() if b'VmService' not in line
                         and b'listening on http' not in line]
                (args.output / f'{peer}-lan.log').write_bytes(b'\n'.join(lines))
                adb(peer, 'shell', 'am', 'force-stop', '--user', '0', FIXTURE)
                # File arguments are fixed and restricted to this new fixture.
                adb(peer, 'shell', 'run-as', FIXTURE, 'rm', '-f',
                    f'{root}/invite', f'{root}/invite.partial', f'{root}/address', checked=False)
            except (RuntimeError, subprocess.TimeoutExpired):
                evidence['pass'] = False
                evidence.setdefault('cleanupUnverified', []).append(peer)
        evidence['priorFixtureFileCount'] = prior
        (args.output / 'lan-evidence.json').write_text(json.dumps(evidence, indent=2) + '\n', encoding='utf-8')
    return 0 if evidence['pass'] else 1


if __name__ == '__main__':
    raise SystemExit(main())

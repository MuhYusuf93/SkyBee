"""Transfer only the synthetic Android photo handoff archives and expectations."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile


FIXTURE = 'com.example.kasir_app.integration'
FILES = {
    'safe.kasirbackup': 64 * 1024 * 1024,
    'simple.kasirbackup': 64 * 1024 * 1024,
    'facts.json': 65536,
}


def transfer(adb, source, destination, namespace):
    def run(device, *args):
        return subprocess.run(
            [adb, '-s', device, *args], capture_output=True, check=True, timeout=120
        ).stdout

    def digest(device, path):
        return run(device, 'shell', 'run-as', FIXTURE, 'sha256sum', path).decode().split()[0]

    for device in (source, destination):
        path = run(device, 'shell', 'run-as', FIXTURE, 'pwd').decode().strip()
        if path not in (f'/data/user/0/{FIXTURE}', f'/data/data/{FIXTURE}'):
            raise RuntimeError('Unexpected Android fixture sandbox')

    base = f'databases/m5132_handoff_{namespace}'
    run(destination, 'shell', 'run-as', FIXTURE, 'mkdir', '-p', f'{base}/import')
    evidence = {}
    with tempfile.TemporaryDirectory(prefix='skybee-photo-fixture-') as workspace:
        for name, limit in FILES.items():
            original, target = f'{base}/export/{name}', f'{base}/import/{name}'
            size = int(run(source, 'shell', 'run-as', FIXTURE, 'stat', '-c', '%s', original))
            if not 0 < size <= limit:
                raise RuntimeError('Handoff input exceeds the synthetic fixture size limit')
            expected = digest(source, original)
            data = run(source, 'exec-out', 'run-as', FIXTURE, 'cat', original)
            if len(data) != size or hashlib.sha256(data).hexdigest() != expected:
                raise RuntimeError('Source checksum does not match bytes received from ADB')
            try:
                current = digest(destination, target)
            except subprocess.CalledProcessError:
                current = None
            if current is None:
                host = Path(workspace) / name
                host.write_bytes(data)
                staging = run(destination, 'shell', 'mktemp', '/data/local/tmp/m5132-XXXXXXXX').decode().strip()
                if not re.fullmatch(r'/data/local/tmp/m5132-[A-Za-z0-9]+', staging):
                    raise RuntimeError('Unexpected temporary path')
                try:
                    run(destination, 'push', str(host), staging)
                    run(destination, 'shell', 'chmod', '644', staging)
                    run(destination, 'shell', f"run-as {FIXTURE} sh -c 'umask 077; set -C; cat {staging} > {target}'")
                    current = digest(destination, target)
                finally:
                    run(destination, 'shell', 'rm', '-f', staging)
            if current != expected:
                raise RuntimeError('Destination checksum does not match the source fixture')
            evidence[name] = {'bytes': size, 'sha256': expected}
    return evidence


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--adb', required=True)
    parser.add_argument('--source', required=True)
    parser.add_argument('--destination', required=True)
    parser.add_argument('--namespace', required=True)
    options = parser.parse_args()
    if not re.fullmatch(r'[0-9]{10,20}', options.namespace):
        parser.error('a unique numeric namespace is required')
    if options.source == options.destination:
        parser.error('source and destination must be different devices')
    print(json.dumps(transfer(options.adb, options.source, options.destination, options.namespace)))

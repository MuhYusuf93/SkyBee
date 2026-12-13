"""Bentuk aset referensi alamat dari dua dump MIT yang dipatok.

Gunakan Python 3.11+ tanpa dependensi. Opsi --sources membaca salinan lokal
bernama regions.sql dan postal.sql. Tanpa opsi, unduh kedua berkas terpatok
sekali untuk persiapan pengembangan, di luar build Flutter.
"""

import argparse
import collections
import hashlib
import json
from pathlib import Path
import re
import sqlite3
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
ASSET = ROOT / 'assets/address/indonesia.sqlite'
VERSION = 1
SOURCES = {
    'regions': (
        'https://raw.githubusercontent.com/cahyadsn/wilayah/1d4becadb3264f6616475f941a4840877c8f3661/db/wilayah.sql',
        'c4c3396d9380d4edee072af1d9dff83573b574d7cd00a6562cf82e200e954031',
    ),
    'postal': (
        'https://raw.githubusercontent.com/cahyadsn/wilayah_kodepos/ba8497156c5cc9bcbfc527f7b8875d403eda2354/db/wilayah_kodepos.sql',
        '7ddc564b45582ffeaa469eddc756b9c0f09c77371e4756577c4b70e346ab8b2c',
    ),
}
TUPLE = re.compile(r"\(\s*'([\d.]+)'\s*,\s*(?:'((?:''|\\.|[^'\\])*)'|(NULL))\s*\)")
ID_PATTERNS = {
    1: re.compile(r'[0-9]{2}'),
    2: re.compile(r'[0-9]{2}\.[0-9]{2}'),
    3: re.compile(r'[0-9]{2}\.[0-9]{2}\.[0-9]{2}'),
    4: re.compile(r'[0-9]{2}\.[0-9]{2}\.[0-9]{2}\.[0-9]{4}'),
}
PREFIX = re.compile(r'^(?:(?:kabupaten|kota)(?:\s+administrasi)?|kab\.)\s+')


def source_rows(key, directory):
    url, sha256 = SOURCES[key]
    if directory:
        raw = (directory / f'{key}.sql').read_bytes()
    else:
        with urlopen(url, timeout=40) as response:
            raw = response.read()
    if hashlib.sha256(raw).hexdigest() != sha256:
        raise ValueError(f'SHA-256 tidak cocok: {key}')
    return [
        (code, None if null else value.replace("''", "'").replace("\\'", "'"))
        for code, value, null in TUPLE.findall(raw.decode('utf-8-sig'))
    ]


def generate(directory, output):
    rows = source_rows('regions', directory)
    postal_rows = source_rows('postal', directory)
    names = dict(rows)
    levels = collections.Counter()
    normalized = []
    for code, name in rows:
        level = len(code.split('.'))
        parent = code.rpartition('.')[0]
        if not ID_PATTERNS[level].fullmatch(code) or not name or not name.strip():
            raise ValueError(f'Wilayah tidak valid: {code}')
        if parent and parent not in names:
            raise ValueError(f'Induk tidak tersedia: {code}')
        name = name.strip()
        levels[level] += 1
        normalized.append((
            code, parent, level, name,
            PREFIX.sub('', name.lower()) if level == 2 else name.lower(),
        ))
    villages = {code for code, _, level, _, _ in normalized if level == 4}
    postal = []
    missing = 0
    for village, code in postal_rows:
        if village not in villages or (code is not None and not re.fullmatch(r'[0-9]{5}', code)):
            raise ValueError(f'Pemetaan tidak valid: {village}')
        if code is None:
            missing += 1
        else:
            postal.append((code, village))
    if len(rows) != len(names) or len(postal_rows) != len(set(postal_rows)):
        raise ValueError('Ada baris duplikat')
    if levels != {1: 38, 2: 514, 3: 7285, 4: 83762} or len(postal) != 83762:
        raise ValueError('Cakupan berubah. Tinjau dataset baru sebelum distribusi.')
    if {village for _, village in postal} != villages:
        raise ValueError('Pemetaan snapshot ini harus mencakup semua desa')

    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix('.sqlite.tmp')
    temporary.unlink(missing_ok=True)
    with sqlite3.connect(temporary) as db:
        db.executescript(f'''
          PRAGMA page_size=4096;
          PRAGMA user_version={VERSION};
          CREATE TABLE region(
            code TEXT PRIMARY KEY, parent TEXT NOT NULL, level INTEGER NOT NULL,
            name TEXT NOT NULL, search_name TEXT NOT NULL
          ) WITHOUT ROWID;
          CREATE TABLE postal(
            code TEXT CHECK(typeof(code)='text' AND code GLOB '[0-9][0-9][0-9][0-9][0-9]'),
            village TEXT NOT NULL REFERENCES region(code),
            PRIMARY KEY(code, village)
          ) WITHOUT ROWID;
        ''')
        db.executemany('INSERT INTO region VALUES(?,?,?,?,?)', sorted(normalized))
        db.executemany('INSERT INTO postal VALUES(?,?)', sorted(postal))
        db.executescript('''
          CREATE INDEX region_parent_name ON region(parent, search_name, code);
          CREATE INDEX region_village_name ON region(search_name, code) WHERE level=4;
          CREATE INDEX postal_village ON postal(village, code);
          VACUUM;
        ''')
        if db.execute('PRAGMA quick_check').fetchone() != ('ok',) or db.execute(
                'PRAGMA foreign_key_check').fetchone() is not None:
            raise ValueError('Integritas basis data referensi gagal')
        plans = {}
        for key, (query, args) in {
            'province': ('SELECT name FROM region WHERE code=?', ('31',)),
            'parent': ('SELECT code,name FROM region WHERE parent=? ORDER BY search_name,code', ('32.73',)),
            'substring': ('SELECT code FROM region WHERE parent=? AND instr(search_name,?)>0 ORDER BY search_name,code', ('32.73', 'dang')),
            'village_name': ('SELECT code FROM region WHERE level=4 AND search_name=?', ('gambir',)),
            'postal': ('SELECT village FROM postal WHERE code=?', ('10110',)),
            'reverse': ('SELECT code FROM postal WHERE village=?', ('31.71.01.1001',)),
        }.items():
            plans[key] = [row[3] for row in db.execute(f'EXPLAIN QUERY PLAN {query}', args)]
    db.close()
    temporary.replace(output)
    print(json.dumps({
        'version': VERSION, 'bytes': output.stat().st_size,
        'sha256': hashlib.sha256(output.read_bytes()).hexdigest(),
        'levels': levels, 'mapped': len(postal), 'missing': missing,
        'postal_codes': len({code for code, _ in postal}), 'query_plans': plans
    }, indent=2))


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--sources', type=Path)
    cli.add_argument('--output', type=Path, default=ASSET)
    args = cli.parse_args()
    generate(args.sources, args.output)

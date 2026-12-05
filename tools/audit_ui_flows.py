"""Inventaris tekstual UI untuk audit dokumentasi, bukan bukti runtime."""
from pathlib import Path
import argparse
import json
import re

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / 'docs/ALUR_LENGKAP_APLIKASI_SKYBEE.md'


def inventory():
    result = []
    for path in sorted((ROOT / 'lib').rglob('*.dart')):
        if 'presentation' not in path.parts and path.parent.name != 'app':
            continue
        source = path.read_text(encoding='utf-8-sig')
        marks = list(re.finditer(
            r'\b(?:Scaffold|AlertDialog|SimpleDialog|BottomSheet|'
            r'showDialog|showModalBottomSheet|showDatePicker|showTimePicker|'
            r'PopupMenuButton|Navigator\.(?:push|pop)|MaterialPageRoute)\b', source))
        classes = re.findall(r'\bclass\s+(\w+)\s+extends\s+(?:StatefulWidget|StatelessWidget)', source)
        if not marks and not classes:
            continue
        result.append({
            'path': path.relative_to(ROOT).as_posix(),
            'classes': classes,
            'surfaces': [{'kind': mark.group(), 'line': source.count('\n', 0, mark.start()) + 1} for mark in marks],
            'labels': list(dict.fromkeys(re.findall(r"(?:tr|message)\(context,\s*'([^']+)'", source))),
        })
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--write-inventory', type=Path)
    args = parser.parse_args()
    rows = inventory()
    if args.write_inventory:
        args.write_inventory.parent.mkdir(parents=True, exist_ok=True)
        args.write_inventory.write_text(json.dumps(rows, indent=2, ensure_ascii=False) + '\n', encoding='utf8')
    text = DOC.read_text(encoding='utf-8-sig') if DOC.exists() else ''
    missing = [row['path'] for row in rows if row['path'] not in text]
    print(json.dumps({'files': len(rows), 'surface_sites': sum(len(row['surfaces']) for row in rows), 'missing': missing}, ensure_ascii=False))
    if missing:
        raise SystemExit(1)


if __name__ == '__main__':
    main()

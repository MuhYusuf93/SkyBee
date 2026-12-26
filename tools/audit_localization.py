"""Validate the Flutter catalogs and generate the semantic message lookup.

Run `flutter gen-l10n` then `python tools/audit_localization.py --write`.
The default quality gate also runs Flutter's ICU parser on isolated inputs.
"""

import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

if __package__:
    from .dart_message_sources import Scanner, enum_members, literal_members, references as message_references
else:
    from dart_message_sources import Scanner, enum_members, literal_members, references as message_references


ROOT = Path(__file__).resolve().parents[1]
IDENTIFIER = r"[a-z][A-Za-z0-9_]*"
PARAMETER = r"[a-zA-Z][A-Za-z0-9_]*"
PARTITION_SIZE = 56
PARAMETER_TYPES = {"String", "Object", "int", "num", "double", "DateTime"}
API = re.compile(r"^  String (?:get (\w+);|(\w+)\(([^)]*)\);)", re.M)


class LocalizationError(ValueError):
    """One diagnostic for invalid input or a stale artifact."""


def need(condition, message):
    if not condition:
        raise LocalizationError(message)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        need(key not in result, f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def read_json(path):
    try:
        data = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
        need(isinstance(data, dict), "Expected an object")
        return data
    except (OSError, ValueError) as error:
        raise LocalizationError(f"{path.name}: {error}") from error


def signatures(catalog, language):
    need(catalog.get("@@locale") == language, f"Incorrect @@locale for {language}")
    messages = {key for key in catalog if not key.startswith("@")}
    for key in sorted(catalog):
        value = catalog[key]
        if key == "@@locale":
            continue
        if key.startswith("@"):
            need(key[1:] in messages and isinstance(value, dict), f"Orphan/invalid metadata {language}:{key}")
            if "description" in value:
                need(isinstance(value["description"], str) and value["description"].strip(), f"Invalid description {language}:{key}")
        else:
            need(re.fullmatch(IDENTIFIER, key) and isinstance(value, str), f"Invalid message {language}:{key}")
    result = {}
    for key in sorted(messages):
        metadata = catalog.get("@" + key, {})
        args = metadata.get("placeholders", {})
        need(isinstance(args, dict), f"Invalid placeholders {language}:{key}")
        for name, specification in args.items():
            need(re.fullmatch(PARAMETER, name) and isinstance(specification, dict), f"Invalid placeholder {language}:{key}:{name}")
            need(specification.get("type") in PARAMETER_TYPES, f"Invalid/missing placeholder type {language}:{key}:{name}")
            need(re.search(r"\{\s*" + re.escape(name) + r"\s*[,}]", catalog[key]), f"Unused placeholder {language}:{key}:{name}")
        result[key] = args
    return result


def check_api(path, expected):
    declarations = {}
    for getter, method, parameters in API.findall(path.read_text(encoding="utf-8")):
        key = getter or method
        args = {}
        if method:
            for declaration in parameters.split(","):
                parts = declaration.strip().split()
                need(len(parts) == 2, f"Unsupported generated signature: {key}")
                kind, name = parts
                args[name] = kind
        declarations[key] = args
    need(set(declarations) == set(expected), "Flutter API/catalog differs. Run flutter gen-l10n.")
    for key, args in expected.items():
        actual = declarations[key]
        need(actual == {name: arg["type"] for name, arg in args.items()}, f"Flutter parameter signature differs: {key}")
        need(not args or list(actual) == list(args), f"Flutter parameter order differs: {key}")


REQUIREMENT_ROW = re.compile(r"^\|\s*(R\d+-\d+)\s*\|", re.M)


def aliases_for(contract, messages):
    aliases = contract["aliases"]
    for old, target in aliases.items():
        need(re.fullmatch(IDENTIFIER, old) and old not in messages and target in messages and not messages[target],
             f"Invalid historical alias {old} → {target}")
    return aliases


def check_references(root, messages, contract):
    aliases = aliases_for(contract, messages)
    encoded = contract["encoded"]
    need(encoded == {"retryAfterSeconds": ["count", "int"]}, "Review the runtime decoder before changing an encoded route")
    for key, (name, kind) in encoded.items():
        metadata = messages.get(key, {})
        need(list(metadata) == [name] and metadata[name]["type"] == kind, f"Invalid encoded route {key}")
    getters = {key for key, args in messages.items() if not args} | aliases.keys()
    references = set()
    families = set()
    parsed = {}
    for source in sorted((root / "lib").rglob("*.dart")):
        if "l10n" in source.parts:
            continue
        relative = source.relative_to(root).as_posix()
        source_text = source.read_text(encoding="utf-8")
        try:
            tokens = tuple(Scanner(source_text).tokens())
        except ValueError as error:
            raise LocalizationError(f"Cannot scan {relative}: {error}") from error
        parsed[relative] = tokens
        callbacks = contract.get("callbacks", {}).get(relative, {})
        for call, value in message_references(tokens, callbacks):
            key = value.value
            if not re.fullmatch(IDENTIFIER, key):
                continue
            if value.kind == "dynamic":
                need(key in contract["families"], f"Unbound dynamic message prefix {key} in {relative}")
                families.add(key)
            else:
                need(key in getters or (call == "AppError" and key in encoded),
                     f"Unbound semantic message {key} in {relative}")
                references.add(key)
    for relative in contract.get("callbacks", {}):
        need(relative in parsed, f"Missing callback source {relative}")
    for prefix, family in contract["families"].items():
        need(family.get("source"), f"Missing dynamic family source for {prefix}")
        suffixes = set(family.get("suffixes", []))
        for producer in family.get("producers", []):
            values = {value.value for call, value in message_references(
                parsed.get(producer["path"], ()), {producer["call"]: producer["argument"]})
                if call == producer["call"] and value.kind == "string"}
            need(values, f"Missing producer {producer['call']} for {prefix}")
            suffixes.update(values)
        for literals in family.get("literals", []):
            variants = set(literal_members(parsed.get(literals["path"], ()), literals["first"],
                                           mapping=literals.get("map", False),
                                           number=literals.get("number", False), loop=literals.get("loop")))
            need(variants, f"Missing literal list starting {literals['first']} for {prefix}")
            suffixes.update(variants)
        for enum in family.get("enums", []):
            try:
                variants = enum_members(parsed.get(enum["path"], ()), enum["name"], enum.get("argument"))
            except ValueError as error:
                raise LocalizationError(f"Malformed enum for {prefix}: {error}") from error
            need(variants, f"Missing enum {enum['name']} for {prefix}")
            excluded = set(enum.get("exclude", []))
            need(excluded <= set(variants), f"Unknown excluded enum member for {prefix}: {excluded - set(variants)}")
            for variant in variants:
                if variant in excluded:
                    continue
                if enum.get("capitalize"):
                    variant = variant[0].upper() + variant[1:]
                suffixes.add(enum.get("before", "") + variant + enum.get("after", ""))
        need(suffixes, f"Dynamic family {prefix} has no finite variants")
        for suffix in sorted(suffixes):
            need(prefix + suffix in getters, f"Missing dynamic message {prefix}{suffix}")
    return len(references), len(families)


def check_requirements(root, groups):
    if not groups:
        return 0
    required = set()
    for section, ranges in groups.items():
        for first, last in ranges:
            required.update(f"R{section}-{number:03d}" for number in range(first, last + 1))
    ids = REQUIREMENT_ROW.findall((root / "docs/REQUIREMENTS.md").read_text(encoding="utf-8"))
    seen, duplicates = set(), set()
    for identifier in ids:
        if identifier in seen:
            duplicates.add(identifier)
        seen.add(identifier)
    need(not duplicates, f"Duplicate requirement IDs: {sorted(duplicates)}")
    need(required <= seen, f"Missing original requirement IDs: {sorted(required - seen)}")
    return len(required)


def generate(messages, aliases):
    bindings = {key: key for key, metadata in messages.items() if not metadata}
    bindings.update(aliases)
    entries = sorted(bindings.items())
    groups = [entries[start:start + PARTITION_SIZE] for start in range(0, len(entries), PARTITION_SIZE)]
    lines = [
        "// Generated by tools/audit_localization.py. Do not edit.",
        "// Source: app_en.arb, app_id.arb and localization_contract.json.",
        "part of 'localization.dart';",
        "",
        "// Sorted upper bounds keep lookup small without allocating a getter map.",
        "const _messageUpperBounds = <String>[",
    ]
    lines.extend(f"  '{group[-1][0]}'," for group in groups[:-1])
    lines.extend([
        "];",
        "",
        "String? _lookupMessage(AppLocalizations l, String key) {",
        "  var low = 0;",
        "  var high = _messageUpperBounds.length;",
        "  while (low < high) {",
        "    final mid = (low + high) >> 1;",
        "    if (key.compareTo(_messageUpperBounds[mid]) <= 0) {",
        "      high = mid;",
        "    } else {",
        "      low = mid + 1;",
        "    }",
        "  }",
        "  return switch (low) {",
    ])
    lines.extend(f"    {index} => _messages{index}(l, key)," for index in range(len(groups)))
    lines.extend(["    _ => null,", "  };", "}", ""])
    for index, group in enumerate(groups):
        lines.append(f"String? _messages{index}(AppLocalizations l, String key) => switch (key) {{")
        for key, getter in group:
            entry = f"  '{key}' => l.{getter},"
            if len(entry) > 80:
                lines.extend([f"  '{key}' =>", f"    l.{getter},"])
            else:
                lines.append(entry)
        lines.extend(["  _ => null,", "};", ""])
    return "\n".join(lines).encode()


def flutter_icu_check(root, directory, messages):
    """Use the pinned Flutter parser, including ICU plural, select and escapes."""
    flutter = shutil.which("flutter")
    need(flutter, "Flutter is required to validate ICU and generated artifacts")
    with tempfile.TemporaryDirectory(prefix="skybee_l10n_") as folder:
        staging = Path(folder)
        destination = staging / "lib/l10n"
        destination.mkdir(parents=True)
        shutil.copyfile(root / "l10n.yaml", staging / "l10n.yaml")
        for language in ("en", "id"):
            shutil.copyfile(directory / f"app_{language}.arb", destination / f"app_{language}.arb")
        (staging / "pubspec.yaml").write_text(
            "name: skybee_l10n_check\nenvironment:\n  sdk: ^3.12.2\n"
            "dependencies:\n  flutter:\n    sdk: flutter\nflutter:\n  generate: true\n", encoding="utf-8")
        result = subprocess.run([flutter, "gen-l10n"], cwd=staging, capture_output=True, text=True, encoding="utf-8", errors="replace")
        need(result.returncode == 0, f"Flutter ICU validation failed:\n{result.stdout}{result.stderr}")
        check_api(destination / "app_localizations.dart", messages)
        for generated in destination.glob("app_localizations*.dart"):
            need(generated.read_text(encoding="utf-8") == (directory / generated.name).read_text(encoding="utf-8"),
                 f"Stale {generated.name}. Run flutter gen-l10n.")


def audit(root, *, write=False, run_flutter=True):
    directory = root / "lib/l10n"
    english, indonesian = (read_json(directory / f"app_{lang}.arb") for lang in ("en", "id"))
    messages = signatures(english, "en")
    translated = signatures(indonesian, "id")
    need(messages.keys() == translated.keys(), f"Locale parity differs: {sorted(messages.keys() ^ translated.keys())}")
    for key, metadata in messages.items():
        need(metadata == translated[key], f"Incompatible placeholders: {key}")
    contract = read_json(directory / "localization_contract.json")
    for key in contract["requiredDescriptions"]:
        for catalog in (english, indonesian):
            need(catalog.get("@" + key, {}).get("description"), f"Required translator context missing: {key}")
    references, families = check_references(root, messages, contract)
    requirements = check_requirements(root, contract.get("originalRequirementIds", {}))
    check_api(directory / "app_localizations.dart", messages)
    if run_flutter:
        flutter_icu_check(root, directory, messages)
    generated = generate(messages, aliases_for(contract, messages))
    output = directory / "localization_messages.g.dart"
    if write:
        with output.open("wb") as file:
            file.write(generated)
    else:
        need(output.exists() and output.read_text(encoding="utf-8").encode() == generated,
             "Stale/missing dynamic lookup. Run python tools/audit_localization.py --write.")
    typed = sum(bool(args) for args in messages.values())
    return (f"{len(messages)} bilingual messages, {typed} typed, {references} static references, "
            f"{families} dynamic prefixes, {requirements} original requirement IDs")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Regenerate the Dart dispatcher")
    args = parser.parse_args()
    try:
        print("OK: " + audit(ROOT, write=args.write))
    except LocalizationError as error:
        parser.exit(1, f"Localization: {error}\n")


if __name__ == "__main__":
    main()

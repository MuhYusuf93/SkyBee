"""Negative fixtures for the localization gate. Run with python -m unittest."""

import json
from pathlib import Path
import shutil
import tempfile
import unittest

from tools.audit_localization import LocalizationError, audit, read_json


class LocalizationAuditTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.directory = self.root / "lib/l10n"
        self.directory.mkdir(parents=True)
        self.source = self.root / "lib/example.dart"
        self.source.write_text("tr(context, 'oldName'); tr(context, 'family_$suffix');", encoding="utf-8")
        self.contract = {
            "aliases": {"oldName": "known_name"},
            "encoded": {"retryAfterSeconds": ["count", "int"]},
            "requiredDescriptions": ["retryAfterSeconds"],
            "families": {"family_": {"source": "Fixture enum", "suffixes": ["one"]}},
        }
        self.write("localization_contract.json", self.contract)
        self.catalogs = {}
        for lang, message in [("id", "Tunggu"), ("en", "Wait")]:
            self.catalogs[lang] = {
                "@@locale": lang, "known_name": message, "family_one": "One",
                "retryAfterSeconds": f"{message} {{count}}",
                "@retryAfterSeconds": {"description": "Count in seconds", "placeholders": {"count": {"type": "int"}}},
            }
            self.save_locale(lang)
        (self.directory / "app_localizations.dart").write_text(
            "  String get known_name;\n  String get family_one;\n  String retryAfterSeconds(int count);\n", encoding="utf-8",
        )

    def write(self, filename, document):
        path = self.directory / filename
        path.write_text(json.dumps(document), encoding="utf-8")
        return path

    def save_locale(self, language):
        self.write(f"app_{language}.arb", self.catalogs[language])

    def run_audit(self, *, write=False):
        return audit(self.root, write=write, run_flutter=False)

    def test_repeated_output_alias_and_underscore(self):
        self.run_audit(write=True)
        output = self.directory / "localization_messages.g.dart"
        first = output.read_bytes()
        self.assertIn(b"'oldName' => l.known_name", first)
        self.assertNotIn(b"=> l.retryAfterSeconds", first)
        self.run_audit(write=True)
        self.assertEqual(output.read_bytes(), first)
        self.run_audit()

    def test_duplicate_root_and_nested_keys(self):
        path = self.directory / "duplicate.arb"
        for payload in ('{"one":"A","one":"B"}', '{"@one":{"type":"int","type":"String"}}'):
            path.write_text(payload, encoding="utf-8")
            with self.assertRaisesRegex(LocalizationError, "Duplicate JSON key"):
                read_json(path)

    def test_missing_locale_entry(self):
        del self.catalogs["id"]["known_name"]
        self.save_locale("id")
        with self.assertRaisesRegex(LocalizationError, "Locale parity"):
            self.run_audit(write=True)

    def test_placeholder_type_mismatch(self):
        self.catalogs["id"]["@retryAfterSeconds"]["placeholders"]["count"]["type"] = "String"
        self.save_locale("id")
        with self.assertRaisesRegex(LocalizationError, "Incompatible placeholders"):
            self.run_audit(write=True)

    @unittest.skipUnless(shutil.which("flutter"), "Flutter ICU parser unavailable")
    def test_malformed_icu_reaches_flutter_validation(self):
        for language in self.catalogs:
            self.catalogs[language]["retryAfterSeconds"] = "{count, plural, other{broken}"
            self.save_locale(language)
        configuration = Path(__file__).resolve().parents[1] / "l10n.yaml"
        shutil.copyfile(configuration, self.root / "l10n.yaml")
        with self.assertRaisesRegex(LocalizationError, "Flutter ICU validation failed"):
            audit(self.root, write=True)

    def test_orphan_metadata(self):
        self.catalogs["id"]["@obsolete"] = {"description": "Orphan"}
        self.save_locale("id")
        with self.assertRaisesRegex(LocalizationError, "Orphan/invalid metadata"):
            self.run_audit(write=True)

    def test_required_metadata(self):
        del self.catalogs["id"]["@retryAfterSeconds"]["description"]
        self.save_locale("id")
        with self.assertRaisesRegex(LocalizationError, "Required translator context"):
            self.run_audit(write=True)

    def test_unknown_direct_reference(self):
        self.source.write_text("tr(context, 'missingMessage');", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Unbound semantic message missingMessage"):
            self.run_audit(write=True)

    def test_unbounded_dynamic_reference(self):
        self.source.write_text("tr(context, 'unbound_$name');", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Unbound dynamic message prefix unbound_"):
            self.run_audit(write=True)

    def test_nested_context_condition_and_interpolated_callback(self):
        self.contract["callbacks"] = {"lib/example.dart": {"t": 0}}
        self.write("localization_contract.json", self.contract)
        self.source.write_text(
            '''// tr(context, 'ignoredComment');
            Text("${t('family_${values['source']}')}");
            tr(current(scope()), active ? 'known_name' : ('missingNested'));
            ''', encoding="utf-8",
        )
        with self.assertRaisesRegex(LocalizationError, "Unbound semantic message missingNested"):
            self.run_audit(write=True)
        self.source.write_text("Text(\"${value.t('undeclared_${data['key']}')}\");", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Unbound dynamic message prefix undeclared_"):
            self.run_audit(write=True)

    def test_callback_enum_and_literal_members_remain_required(self):
        self.contract["families"]["family_"] = {
            "source": "Fixture domains",
            "enums": [{"path": "lib/example.dart", "name": "SomeKind"}],
            "literals": [{"path": "lib/example.dart", "first": "one"}],
        }
        self.write("localization_contract.json", self.contract)
        for code, missing in [
            ("enum SomeKind { one, newEnum } const variants = ['one'];", "newEnum"),
            ("enum SomeKind { one(1); const SomeKind(this.id); final int id; } const variants = ['one', 'newList'];", "newList"),
        ]:
            self.source.write_text(code, encoding="utf-8")
            with self.assertRaisesRegex(LocalizationError, f"Missing dynamic message family_{missing}"):
                self.run_audit(write=True)

    def test_removing_same_persisted_variant_from_both_locales_fails(self):
        for language, catalog in self.catalogs.items():
            del catalog["family_one"]
            self.save_locale(language)
        api = self.directory / "app_localizations.dart"
        api.write_text(api.read_text(encoding="utf-8").replace("  String get family_one;\n", ""), encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Missing dynamic message family_one"):
            self.run_audit(write=True)

    def test_persisted_reason_and_switch_branch_are_checked(self):
        for usage in (
            "final row = {'reason_key': 'missingReason'};",
            "final row = {'reason_key': active ? 'missingReason' : 'known_name'};",
            "localizedMessage(labels(), switch (kind) { 1 => 'missingReason', _ => 'known_name' });",
            "AppError(ok ? 'known_name' : 'missingReason');",
        ):
            self.source.write_text(usage, encoding="utf-8")
            with self.assertRaisesRegex(LocalizationError, "Unbound semantic message missingReason"):
                self.run_audit(write=True)

    def test_requirements_allow_additions_and_reject_renaming_or_duplication(self):
        self.contract["originalRequirementIds"] = {"01": [[1, 2]]}
        self.write("localization_contract.json", self.contract)
        docs = self.root / "docs"
        docs.mkdir()
        table = docs / "REQUIREMENTS.md"
        valid = "| R01-001 | Seed |\n| R01-002 | Legacy |\n| R01-003 | Added |\n"
        table.write_text(valid, encoding="utf-8")
        self.assertIn("2 original requirement IDs", self.run_audit(write=True))
        table.write_text(valid.replace("R01-002", "R01-004"), encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Missing original requirement IDs"):
            self.run_audit()
        table.write_text(valid + "| R01-003 | Duplicate |\n", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Duplicate requirement IDs"):
            self.run_audit()

    def test_maintenance_producer_variant_needs_translation(self):
        self.contract["families"]["family_"]["producers"] = [
            {"path": "lib/example.dart", "call": "finish", "argument": 1},
        ]
        self.write("localization_contract.json", self.contract)
        self.source.write_text("finish('failed', 'newPersistedReason');", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Missing dynamic message family_newPersistedReason"):
            self.run_audit(write=True)

    def test_numeric_choice_list_is_bound_to_its_producing_loop(self):
        self.contract["families"]["family_"]["literals"] = [
            {"path": "lib/example.dart", "first": "1", "number": True, "loop": "choice"},
        ]
        self.write("localization_contract.json", self.contract)
        for language, catalog in self.catalogs.items():
            catalog.update(family_1="One", family_2="Two")
            self.save_locale(language)
        api = self.directory / "app_localizations.dart"
        api.write_text(api.read_text(encoding="utf-8") + "  String get family_1;\n  String get family_2;\n", encoding="utf-8")
        self.source.write_text(
            "final steps = [1, 3, 4]; final labels = [for (final choice in [1, 2]) tr(ctx(), 'family_$choice')];",
            encoding="utf-8",
        )
        self.run_audit(write=True)
        self.source.write_text(
            "final steps = [1, 3, 4]; final labels = [for (final choice in [1, 2, 5]) tr(ctx(), 'family_$choice')];",
            encoding="utf-8",
        )
        with self.assertRaisesRegex(LocalizationError, "Missing dynamic message family_5"):
            self.run_audit(write=True)

    def test_invalid_alias_and_missing_manifest_variant(self):
        self.contract["aliases"]["oldName"] = "missing"
        self.write("localization_contract.json", self.contract)
        with self.assertRaisesRegex(LocalizationError, "Invalid historical alias"):
            self.run_audit(write=True)
        self.contract["aliases"]["oldName"] = "known_name"
        self.contract["families"]["family_"]["suffixes"].append("two")
        self.write("localization_contract.json", self.contract)
        with self.assertRaisesRegex(LocalizationError, "Missing dynamic message family_two"):
            self.run_audit(write=True)

    def test_stale_output(self):
        with self.assertRaisesRegex(LocalizationError, "Stale/missing dynamic lookup"):
            self.run_audit()
        self.run_audit(write=True)
        (self.directory / "localization_messages.g.dart").write_text("stale", encoding="utf-8")
        with self.assertRaisesRegex(LocalizationError, "Stale/missing dynamic lookup"):
            self.run_audit()


if __name__ == "__main__":
    unittest.main()

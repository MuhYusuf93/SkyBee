/// Preset-owned options share the existing policy row and its revision.
/// Until legacy UI preferences are imported, NULL records the pending cutover.
const checkoutPreferencesSchema = [
  'ALTER TABLE store_feature_policy ADD COLUMN checkout_flags INTEGER NOT NULL DEFAULT 15 CHECK(checkout_flags BETWEEN 0 AND 31 AND ((checkout_flags & 16)=0 OR (checkout_flags & 4)<>0))',
  'ALTER TABLE cart_drafts ADD COLUMN member_prepared INTEGER NOT NULL DEFAULT 0 CHECK(member_prepared IN (0,1))',
];

final storeProfileSchema = <String>[
  'ALTER TABLE onboarding_progress ADD COLUMN adaptive_setup INTEGER NOT NULL DEFAULT 0 CHECK(adaptive_setup IN (0,1))',
  "ALTER TABLE store_feature_policy ADD COLUMN management_mode TEXT NOT NULL DEFAULT 'pin' CHECK(management_mode IN ('pin','localOwner'))",
  "ALTER TABLE store_feature_policy ADD COLUMN profile_origin TEXT CHECK(profile_origin IN ('simple','growing','advanced','custom'))",
  "ALTER TABLE store_feature_policy ADD COLUMN profile_status TEXT NOT NULL DEFAULT 'migrated' CHECK(profile_status IN ('migrated','preset','customized','customTemplate'))",
  'ALTER TABLE store_feature_policy ADD COLUMN profile_template_version INTEGER NOT NULL DEFAULT 0 CHECK(profile_template_version>=0)',
  'ALTER TABLE store_feature_policy ADD COLUMN store_ui_flags INTEGER CHECK(store_ui_flags BETWEEN 0 AND 63)',
  "ALTER TABLE store_feature_policy ADD COLUMN member_identity_mode TEXT NOT NULL DEFAULT 'legacyPhone' CHECK(member_identity_mode IN ('legacyPhone','uniqueName','requiredPhone'))",
  'ALTER TABLE store_feature_policy ADD COLUMN profile_features INTEGER NOT NULL DEFAULT 1023 CHECK(profile_features BETWEEN 0 AND 1023)',
  'CREATE INDEX customers_identity_name ON customers(normalized_name COLLATE BINARY,id COLLATE BINARY)',
  'ALTER TABLE customers ADD COLUMN identity_optional_phone INTEGER NOT NULL DEFAULT 0 CHECK(identity_optional_phone IN (0,1))',
  'DROP TRIGGER member_phone_insert',
  'DROP TRIGGER member_phone_update',
  for (final event in [
    'INSERT',
    'UPDATE OF name,normalized_name,phone_e164,phone_number,profile_version,identity_optional_phone',
  ])
    '''CREATE TRIGGER member_phone_${event == 'INSERT' ? 'insert' : 'update'}
    BEFORE $event ON customers WHEN NEW.profile_version=1 AND (
      (NEW.phone_e164 IS NULL AND (
        NEW.phone_number IS NOT NULL OR NEW.identity_optional_phone<>1 OR
        (SELECT member_identity_mode FROM store_feature_policy WHERE id=1)<>'uniqueName'
      )) OR
      (NEW.phone_e164 IS NOT NULL AND (
        NEW.phone_number IS NOT NEW.phone_e164 OR NEW.identity_optional_phone<>0 OR
        EXISTS(SELECT 1 FROM customers c WHERE c.phone_e164=NEW.phone_e164 AND c.id<>NEW.id)
      )) OR
      ((SELECT member_identity_mode FROM store_feature_policy WHERE id=1)='uniqueName' AND
        EXISTS(SELECT 1 FROM customers c WHERE c.normalized_name=NEW.normalized_name AND c.id<>NEW.id))
    ) BEGIN SELECT RAISE(ABORT,'invalid_member_identity'); END''',
];

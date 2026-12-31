const productPhotoVersion = 94;

const productPhotoMigration = [
  '''ALTER TABLE store_settings ADD COLUMN product_photos_enabled
     INTEGER NOT NULL DEFAULT 0 CHECK(product_photos_enabled IN (0,1))''',
  '''CREATE TABLE product_photos(
    product_id TEXT PRIMARY KEY NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    asset_id TEXT NOT NULL UNIQUE CHECK(length(asset_id)=32 AND asset_id NOT GLOB '*[^a-f0-9]*'),
    sha256 TEXT NOT NULL CHECK(length(sha256)=64 AND sha256 NOT GLOB '*[^a-f0-9]*'),
    bytes INTEGER NOT NULL CHECK(typeof(bytes)='integer' AND bytes BETWEEN 1 AND 1048576),
    width INTEGER NOT NULL CHECK(typeof(width)='integer' AND width BETWEEN 1 AND 800),
    height INTEGER NOT NULL CHECK(typeof(height)='integer' AND height BETWEEN 1 AND 800)
  ) WITHOUT ROWID''',
];

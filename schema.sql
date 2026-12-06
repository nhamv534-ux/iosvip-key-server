CREATE TABLE IF NOT EXISTS keys (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  key_hash TEXT NOT NULL UNIQUE,
  key_hint TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT 'IOSVIP',
  created_at INTEGER NOT NULL,
  expires_at INTEGER,
  activated_at INTEGER,
  device_id TEXT,
  revoked INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS idx_keys_created_at ON keys(created_at);

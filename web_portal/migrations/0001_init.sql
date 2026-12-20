-- Sri Sathya Sai District RSK Fodder Management (FMIS) — D1 Schema
-- Matches the Flutter Android SQLite schema 1:1 with Google OAuth & release tracking.

CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT UNIQUE NOT NULL,
  display_name TEXT NOT NULL,
  email TEXT UNIQUE,
  google_sub TEXT UNIQUE,
  password_hash TEXT NOT NULL DEFAULT '',
  password_salt TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL CHECK(role IN ('admin', 'mandal', 'field')),
  mandal TEXT NOT NULL DEFAULT '',
  rsk_code TEXT NOT NULL DEFAULT '',
  active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL,
  expires_at TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY(user_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS villages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  rsk_code TEXT NOT NULL,
  rsk_name TEXT NOT NULL,
  mandal TEXT NOT NULL,
  gp TEXT NOT NULL,
  village TEXT NOT NULL,
  active INTEGER NOT NULL DEFAULT 1,
  UNIQUE(rsk_code, gp, village)
);

CREATE TABLE IF NOT EXISTS reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  client_uuid TEXT UNIQUE NOT NULL,
  village_id INTEGER NOT NULL,
  period TEXT NOT NULL,
  vaa_name TEXT NOT NULL DEFAULT '',
  vaha_name TEXT NOT NULL DEFAULT '',
  cattle INTEGER NOT NULL DEFAULT 0,
  buffalo INTEGER NOT NULL DEFAULT 0,
  sheep INTEGER NOT NULL DEFAULT 0,
  goats INTEGER NOT NULL DEFAULT 0,
  dry_available REAL NOT NULL DEFAULT 0,
  green_available REAL NOT NULL DEFAULT 0,
  dry_required REAL NOT NULL DEFAULT 0,
  green_required REAL NOT NULL DEFAULT 0,
  ind_farmers INTEGER NOT NULL DEFAULT 0,
  ind_acres REAL NOT NULL DEFAULT 0,
  ind_expected_mt REAL NOT NULL DEFAULT 0,
  comm_acres REAL NOT NULL DEFAULT 0,
  comm_expected_mt REAL NOT NULL DEFAULT 0,
  tank_proposed_acres REAL NOT NULL DEFAULT 0,
  tank_sown_acres REAL NOT NULL DEFAULT 0,
  tank_expected_mt REAL NOT NULL DEFAULT 0,
  seed_variety TEXT NOT NULL DEFAULT '',
  seed_received_kg REAL NOT NULL DEFAULT 0,
  seed_distributed_kg REAL NOT NULL DEFAULT 0,
  seed_additional_kg REAL NOT NULL DEFAULT 0,
  farmers_given_seed INTEGER NOT NULL DEFAULT 0,
  trough_total INTEGER NOT NULL DEFAULT 0,
  trough_water INTEGER NOT NULL DEFAULT 0,
  trough_repair INTEGER NOT NULL DEFAULT 0,
  trough_additional INTEGER NOT NULL DEFAULT 0,
  water_shortage INTEGER NOT NULL DEFAULT 0,
  drought_measures TEXT NOT NULL DEFAULT '',
  immediate_fodder_needed_mt REAL NOT NULL DEFAULT 0,
  remarks TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'Submitted',
  review_note TEXT NOT NULL DEFAULT '',
  created_by INTEGER,
  verified_by TEXT,
  verified_at TEXT,
  updated_at TEXT NOT NULL,
  UNIQUE(village_id, period),
  FOREIGN KEY(village_id) REFERENCES villages(id)
);

CREATE TABLE IF NOT EXISTS app_releases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  version TEXT UNIQUE NOT NULL,
  build_number INTEGER NOT NULL DEFAULT 1,
  download_url TEXT NOT NULL,
  release_notes TEXT NOT NULL DEFAULT '',
  force_update INTEGER NOT NULL DEFAULT 0,
  published_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS audit_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  report_id INTEGER,
  actor TEXT NOT NULL,
  action TEXT NOT NULL,
  note TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_reports_period ON reports(period);
CREATE INDEX IF NOT EXISTS idx_reports_village ON reports(village_id);
CREATE INDEX IF NOT EXISTS idx_villages_mandal ON villages(mandal);
CREATE INDEX IF NOT EXISTS idx_villages_rsk ON villages(rsk_code);

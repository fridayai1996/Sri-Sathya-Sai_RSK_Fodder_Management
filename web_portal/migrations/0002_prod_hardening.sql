-- Sri Sathya Sai District RSK Fodder Management (FMIS) — Production Hardening Migration
-- Backward-compatible with 0001_init.sql.

-- IP + bucket sliding/fixed-window rate limit counters for auth endpoints
CREATE TABLE IF NOT EXISTS rate_limits (
  bucket TEXT NOT NULL,
  window_start INTEGER NOT NULL,
  count INTEGER NOT NULL DEFAULT 1,
  expires_at INTEGER NOT NULL,
  PRIMARY KEY (bucket, window_start)
);

-- Optional SHA-256 checksum for APK release integrity verification
ALTER TABLE app_releases ADD COLUMN sha256 TEXT NOT NULL DEFAULT '';

-- Performance & housekeeping indexes
CREATE INDEX IF NOT EXISTS idx_rate_limits_expires ON rate_limits(expires_at);
CREATE INDEX IF NOT EXISTS idx_sessions_expires ON sessions(expires_at);
CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_created ON audit_log(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_log_report ON audit_log(report_id);
CREATE INDEX IF NOT EXISTS idx_reports_updated ON reports(updated_at DESC);

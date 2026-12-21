# API Reference — SSS RSK FMIS (`v1.3.0`)

Complete REST API specification for the Cloudflare Worker + D1 backend (`web_portal/src/worker.js`, migration `0001_init.sql` + `0002_prod_hardening.sql`).

- **Production Base URL:** `https://sss-rsk-fmis.sss-collector-peshi.workers.dev`
- **Authentication:** `Authorization: Bearer <token>` (7-day random 32-byte token stored SHA-256 hashed in D1 `sessions`).
- **Content Type:** `application/json; charset=utf-8` (except `/api/export/csv`, which returns `text/csv`).
- **Body Size Caps:** 100 KB standard requests · 2 MB batch endpoints (`/api/reports/sync`, `/api/villages/import`).
- **CORS:** `Access-Control-Allow-Origin: *`, methods `GET, POST, PUT, PATCH, DELETE, OPTIONS`, headers `Content-Type, Authorization`.
- **Security Headers (all responses, incl. static assets):** `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `X-Frame-Options: DENY`.
- **Static Asset Proxy:** Serves PWA assets from Workers Assets (with GitHub raw fallback supporting `/`, `/manifest.json`, `/sw.js`, and `/assets/*` with MIME checks and path traversal protection).

---

## 1. Health, Configuration & App Updates

### `GET /api/health`
Lightweight D1 connectivity probe (skips seeding).

**Auth:** Public

**Response `200 OK`:**
```json
{
  "ok": true,
  "db": "ok",
  "version": "1.3.0",
  "time": "2026-12-21T07:15:00.000Z"
}
```
Returns `503 Service Unavailable` with `{ "ok": false, "db": "error", "version": "1.3.0", "time": "..." }` if D1 fails.

### `GET /api/config`
Returns public runtime configuration for Web and Android clients.

**Auth:** Public

**Response `200 OK`:**
```json
{
  "version": "1.3.0",
  "pilot_mode": true,
  "google_enabled": false,
  "google_client_id": null,
  "github_repo": "fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management"
}
```

### `GET /api/version`
Returns the latest Android APK release stored in D1 (`app_releases`, ordered by `build_number DESC, id DESC`). Includes optional `sha256` checksum (requires migration `0002_prod_hardening.sql`; returns `null` gracefully pre-migration).

**Auth:** Public

**Response `200 OK`:**
```json
{
  "version": "1.3.0",
  "tag": "v1.3.0-pilot",
  "build_number": 4,
  "download_url": "https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/download/v1.3.0-pilot/SSS-RSK-FMIS-v1.3.0-pilot.apk",
  "release_notes": "Two-way offline sync, SHA-256 checksum & force-update support, installable EN/Telugu PWA.",
  "force_update": false,
  "sha256": "<64-hex-lowercase-or-null>",
  "published_at": "2026-12-21T07:15:00.000Z"
}
```
Returns `404` if no release exists.

### `POST /api/releases`
Publishes or updates an APK release entry in `app_releases`. `download_url` must use `https://`. `sha256` is optional (must be 64 hex chars if provided; returns `503` if submitted before `0002_prod_hardening.sql` is applied).

**Auth:** `admin` only (`403` otherwise)

**Request:**
```json
{
  "version": "1.3.0",
  "build_number": 4,
  "download_url": "https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/download/v1.3.0-pilot/SSS-RSK-FMIS-v1.3.0-pilot.apk",
  "release_notes": "Release summary",
  "force_update": false,
  "sha256": "<optional-64-hex-sha256>"
}
```

**Response `201 Created`:**
```json
{
  "ok": true,
  "version": "1.3.0",
  "build_number": 4,
  "sha256": "<64-hex-lowercase-or-null>"
}
```

---

## 2. Authentication & Rate Limiting

`/api/auth/login` and `/api/auth/google` enforce D1-backed IP rate limiting (**20 attempts per IP per 15 minutes** → HTTP `429 Too Many Requests` with `Retry-After` header). Fails open gracefully if `0002_prod_hardening.sql` (`rate_limits` table) has not yet been applied.

### `POST /api/auth/login`
Authenticates an active local user (PBKDF2-SHA256, 50,000 iterations, per-user salt, timing-safe compare).

**Auth:** Public

**Request:** `{ "username": "admin", "password": "your-password" }`

**Response `200 OK`:**
```json
{
  "token": "<64-char-hex-session-token>",
  "user": {
    "id": 1,
    "username": "admin",
    "display_name": "District Admin (Pilot)",
    "email": null,
    "role": "admin",
    "mandal": "",
    "rsk_code": "",
    "active": true
  }
}
```
**Errors:** `400` missing credentials · `401` invalid username/password · `429` rate limit exceeded.

### `POST /api/auth/google`
Verifies a Google ID token against `https://oauth2.googleapis.com/tokeninfo` (validates `iss`, `sub`, `email`, `email_verified === "true"`, `aud` against comma-separated `env.GOOGLE_CLIENT_ID`, and `exp`). Auto-provisions new verified Google users as least-privilege `field` accounts with empty `mandal`/`rsk_code` until an Admin assigns scope.

**Auth:** Public

**Request:** `{ "id_token": "<google-jwt-id-token>" }`

**Response `200 OK`:** Same `{ token, user }` payload as `/api/auth/login`.

**Errors:** `501` (`code: "GOOGLE_NOT_CONFIGURED"`) if `GOOGLE_CLIENT_ID` is unset · `400` missing token · `401` verification failure · `403` deactivated account · `429` rate limit exceeded.

### `GET /api/auth/me`
Returns the authenticated user profile (`{ "user": { ... } }`, including `active: true`).

**Auth:** Bearer token (any role)

### `POST /api/auth/logout`
Revokes the current session token from D1 `sessions` (`{ "ok": true }`).

**Auth:** Bearer token (any role)

---

## 3. Admin User Management & Audit Log

User endpoints **never** expose `password_hash`, `password_salt`, or `google_sub`.

### `GET /api/users`
Lists all user accounts.

**Auth:** `admin` only (`403` otherwise)

**Response `200 OK`:**
```json
{
  "users": [
    {
      "id": 1,
      "username": "admin",
      "display_name": "District Admin (Pilot)",
      "email": null,
      "role": "admin",
      "mandal": "",
      "rsk_code": "",
      "active": true,
      "auth_type": "local",
      "created_at": "2026-12-20T18:00:00.000Z"
    }
  ]
}
```
`auth_type` is `"local"`, `"google"`, or `"both"`.

### `POST /api/users`
Creates a local user account. Requires `password` ≥ 12 characters, valid `role` (`admin` | `mandal` | `field`), and required scope (`mandal` for `mandal` role; `rsk_code` for `field` role).

**Auth:** `admin` only

**Request:**
```json
{
  "username": "mandal_penukonda",
  "display_name": "Penukonda Verifier",
  "email": "verifier@example.gov.in",
  "password": "<12+-char-unique-password>",
  "role": "mandal",
  "mandal": "Penukonda",
  "rsk_code": "",
  "active": true
}
```

**Response `201 Created`:** `{ "user": { ... } }`

**Errors:** `400` validation or missing scope · `409` duplicate username or email.

### `PATCH /api/users/:id`
Updates `display_name`, `role`, `mandal`, `rsk_code`, `active`, or optional `password` (≥ 12 chars). Primary workflow for assigning Mandal/RSK scope to newly onboarded Google accounts. Blocks self-deactivation/self-demotion; revokes active sessions when `active: false`.

**Auth:** `admin` only

**Response `200 OK`:** `{ "user": { ... } }`

### `GET /api/audit[?report_id=<int>]`
Returns the latest **100** rows from `audit_log` (optionally filtered by `report_id`).

**Auth:** `admin` only

**Response `200 OK`:**
```json
{
  "audit": [
    {
      "id": 1,
      "report_id": 12,
      "actor": "admin",
      "action": "verified",
      "note": "",
      "created_at": "2026-12-21T07:10:00.000Z"
    }
  ]
}
```

---

## 4. Villages (RSK Master)

Upserts use `ON CONFLICT(rsk_code, gp, village) DO UPDATE` to preserve `villages.id` foreign key references on existing reports.

### `GET /api/villages`
Lists villages scoped to caller's role (`admin`: all; `mandal`: matching `mandal`; `field`: matching `rsk_code`).

**Auth:** Bearer token (any role)

### `POST /api/villages`
Inserts or updates a single village record.

**Auth:** `admin` only · **Response `201 Created`:** `{ "ok": true }`

### `POST /api/villages/import`
Bulk-imports up to **1,000** village records per batch (2 MB max body).

**Auth:** `admin` only · **Request:** `{ "villages": [ { "rsk_code", "rsk_name", "mandal", "gp", "village", "active" } ] }` · **Response `200 OK`:** `{ "imported": 348 }`

---

## 5. Dashboard & Aggregation

### `GET /api/dashboard?period=YYYY-MM`
Returns role-scoped district/mandal KPIs (`stats`) and per-mandal summary rows (`mandal_summary`). Defaults `period` to current UTC `YYYY-MM`.

**Invariants:** Excludes `Draft` reports from counted metrics; keeps Dry & Green separate; excludes expected future production from physical stock; sums local village deficits (`max(0, required - available)`).

**Auth:** Bearer token (any role)

---

## 6. Village Reports, Two-Way Offline Sync & Verification

All report endpoints enforce parameterized SQL, valid `YYYY-MM` periods, bounded numeric fields, max string lengths, RBAC scope checks, and Verified lock for `field` users. Timestamps are UTC ISO-8601 (`...Z`).

### `GET /api/reports[?period=YYYY-MM]`
Lists role-scoped reports enriched with calculated fields (`dry_gap`, `green_gap`, `dry_deficit`, `green_deficit`, `expected_production_mt`, `seed_balance_kg`, `troughs_empty`, `water_fill_pct`, `has_deficit`, `deficit_flag`, `is_critical`, `review_issues`, `data_check`).

**Auth:** Bearer token (any role)

### `POST /api/reports`
Creates (`201`) or updates (`200`) the unique report for `(village_id, period)`. Supports lookup by `(rsk_code, gp?, village)` when `village_id` is omitted. Logs an entry in `audit_log`.

**Auth:** Bearer token.
- `field`: scoped to own `rsk_code`, limited to `Draft` / `Submitted`, locked out of `Verified` reports (`403`).
- `mandal`: scoped to own `mandal`; may set `Draft`, `Submitted`, `Verified`, or `Needs Revision` (with `review_note`, max 500 chars).
- `admin`: full access including `Verified` and `Needs Revision` (with `review_note`).

**Response `200 OK` / `201 Created`:** `{ "report": { ...enrichedReport } }`

### `POST /api/reports/sync`
Batch idempotent two-way offline sync endpoint (max **100** reports per batch, 2 MB body cap). Matches existing records by `client_uuid` or `(village_id | rsk_code + gp? + village, period)`. Respects RBAC scope, Verified lock for `field` users, and newer `updated_at` timestamps.

**Auth:** Bearer token (any role)

**Request:**
```json
{
  "reports": [
    {
      "client_uuid": "550e8400-e29b-41d4-a716-446655440000",
      "village_id": 1,
      "rsk_code": "RSK-PTP-01",
      "gp": "Puttaparthi GP",
      "village": "Puttaparthi Rural",
      "period": "2026-12",
      "status": "Submitted",
      "updated_at": "2026-12-21T07:05:00.000Z",
      "review_note": ""
    }
  ]
}
```
*(Include all 37 form fields listed in [`docs/DATA_DICTIONARY.md`](DATA_DICTIONARY.md).)*

**Response `200 OK`:**
```json
{
  "synced": ["550e8400-e29b-41d4-a716-446655440000"],
  "skipped": [
    { "client_uuid": "...", "id": 11, "reason": "already_synced" }
  ],
  "conflicts": [
    {
      "client_uuid": "...",
      "id": 10,
      "server_client_uuid": "...",
      "reason": "verified_locked | forbidden_scope | village_not_found | validation_error | invalid_client_uuid | server_newer | duplicate_village_period | invalid_payload",
      "error": "Human-readable reason"
    }
  ],
  "server_time": "2026-12-21T07:15:00.000Z"
}
```

### `POST /api/reports/:id/verify`
Transitions a report to `Verified`, records `verified_by` and `verified_at`, clears `review_note`, and logs `verified` in `audit_log`.

**Auth:** `admin` or `mandal` (scoped to own mandal) · **Response `200 OK`:** `{ "ok": true }`

### `POST /api/reports/:id/return`
Returns a report with status `Needs Revision` and optional `note` feedback; logs `returned` in `audit_log`.

**Auth:** `admin` or `mandal` (scoped to own mandal) · **Request:** `{ "note": "..." }` · **Response `200 OK`:** `{ "ok": true }`

### `DELETE /api/reports/:id`
Deletes a report and records the deletion in `audit_log`.

**Auth:** `admin` only · **Response `200 OK`:** `{ "ok": true, "id": 12 }`

---

## 7. CSV Export

### `GET /api/export/csv`
Downloads a role-scoped **49-column** RFC-4180 CSV (`sss_rsk_fodder_reports_YYYY-MM-DD.csv`) with spreadsheet formula-injection neutralization matching Excel `FORM RESPONSES` columns 1–38 plus calculated/audit columns 39–49.

**Auth:** Bearer token (any role) · **Response `200 OK`:** `Content-Type: text/csv; charset=utf-8`

# SSS RSK FMIS — Web Portal & Cloudflare Worker API

Unified installable **Progressive Web App (PWA)** and **Cloudflare Worker + D1** backend for the **Sri Sathya Sai District RSK Fodder Management Information System**.

- **Live Portal:** `https://sss-rsk-fmis.sss-collector-peshi.workers.dev`
- **Cloudflare Worker:** `sss-rsk-fmis`
- **Cloudflare D1 Database:** `sss-rsk-fmis-db` (`72f4c416-2a58-410e-acf0-d2aabab074b7`)
- **Zero Build Step / Zero Runtime npm Dependencies**

## Free-Tier Architecture

| Layer | Service | Role |
|---|---|---|
| **Static Web UI & PWA** | Cloudflare Workers Static Assets (`public/`) | Serves `index.html`, `manifest.json`, `sw.js`, and district logos/hero |
| **API Runtime** | Cloudflare Worker (`src/worker.js`) | Auth, RBAC, 37-field report enrichment, CSV export, APK release checks |
| **Database** | Cloudflare D1 (`migrations/*.sql`) | Shared SQLite edge database synced with the offline-first Android app |
| **Offline Shell** | Service Worker (`public/sw.js`) | Caches app shell & logos only; **never caches `/api/*` auth responses** |
| **APK Hosting** | GitHub Releases | Hosts signed/pilot Android APKs referenced by `/api/version` |

### Key Web Portal Features
- **Installable PWA** on desktop Chrome/Edge and Android (`manifest.json` + `sw.js`).
- **Bilingual UI:** English / Telugu (`తెలుగు`) toggle persisted in `localStorage`.
- **Live Health Indicator:** Polls `GET /api/health` quietly in the top bar (falls back gracefully on older worker deployments).
- **Pending Villages & Mandal Drill-Down:** Track villages awaiting submission for the selected month and click any Mandal row to jump straight to filtered Reports.
- **Live 37-Field Calculations & REVIEW Warnings:** Shows Dry gap, Green gap, Empty troughs, Expected future production, Critical (<50%), and Excel REVIEW checks in real time while typing.
- **Admin & APK Tab:**
  - **APK Release Manager** with optional SHA-256 checksum & force-update toggle.
  - **User Management** (`GET/POST /api/users`, `PATCH /api/users/:id`) to assign Mandal/RSK scope to newly onboarded Google accounts and toggle active status.
  - **Audit Log Viewer** (`GET /api/audit`, latest 100 entries).
  - **Add Single Village** (`POST /api/villages`) and **RFC-4180 Bulk RSK CSV Importer** (`POST /api/villages/import`).
  - **Google OAuth 2.0 Setup Card** with one-click copy of the exact authorized origin.

## Directory Structure

```text
web_portal/
├── migrations/
│   ├── 0001_init.sql             # Core D1 schema (users, sessions, villages, reports, app_releases, audit_log)
│   └── 0002_prod_hardening.sql   # Production hardening migration (rate limits, sha256, indexes)
├── public/
│   ├── index.html                # Single-file zero-build bilingual PWA portal
│   ├── manifest.json             # Web App Manifest (installable PWA)
│   ├── sw.js                     # Offline app-shell service worker (excludes /api/*)
│   └── assets/                   # Official AP Govt emblem, SSS logo, dashboard hero
├── src/
│   └── worker.js                 # Cloudflare Worker REST API + asset fallback
├── wrangler.jsonc                # Worker & D1 binding config
└── README.md
```

## Local Development

1. Ensure Node.js 20+ is installed (uses `npx wrangler` without extra app dependencies).
2. Apply migrations to a local D1 database:
   ```bash
   cd web_portal
   npx wrangler d1 migrations apply sss-rsk-fmis-db --local
   ```
3. Run the local Worker + static portal:
   ```bash
   npx wrangler dev
   ```
4. Open `http://localhost:8787`.

On first request against an empty database, the Worker automatically seeds pilot accounts, sample villages, sample reports, and release metadata.

## D1 Migrations (Remote / Production)

Apply SQL migrations to the production D1 database:

```bash
cd web_portal
npx wrangler d1 migrations apply sss-rsk-fmis-db --remote
```

## Secrets & Google Sign-In

1. In **Google Cloud Console**, create an OAuth 2.0 **Web application** Client ID.
2. Add this exact **Authorized JavaScript Origin**:
   ```text
   https://sss-rsk-fmis.sss-collector-peshi.workers.dev
   ```
3. (Optional) Add your Android SHA-1 OAuth Client IDs as a comma-separated list.
4. Set the Worker secret:
   ```bash
   cd web_portal
   npx wrangler secret put GOOGLE_CLIENT_ID
   ```

The Web and Android Google Sign-In buttons activate automatically once `GOOGLE_CLIENT_ID` is configured (`GET /api/config` reports `google_enabled: true`).

## Deployment

```bash
cd web_portal
npx wrangler deploy
```

> **Note:** Before district-wide rollout, set `PILOT_MODE` to `"false"` in `wrangler.jsonc` (or Worker vars), deactivate/change pilot passwords, and import the official 348 RSK Master CSV in **Admin & APK**.

## Verification

Validate the portal assets locally without deploying:

```bash
# Service worker syntax
node --check web_portal/public/sw.js

# Inline <script> syntax in index.html & manifest.json validity
node -e "const fs=require('fs'); const html=fs.readFileSync('web_portal/public/index.html','utf8'); const m=html.match(/<script>([\s\S]*?)<\/script>/); if(!m) process.exit(1); fs.writeFileSync('.tmp_index_check.js', m[1]);"
node --check .tmp_index_check.js && rm .tmp_index_check.js
node -e "JSON.parse(require('fs').readFileSync('web_portal/public/manifest.json','utf8')); console.log('manifest.json OK');"
```

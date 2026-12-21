<p align="center">
  <img src="docs/assets/rsk_fmis_app_icon.png" alt="RSK-FMIS App Logo" width="112" height="112" />
</p>

# Sri Sathya Sai District — RSK Fodder Management (FMIS)

[![Latest Release](https://img.shields.io/github/v/release/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management?label=Android%20APK&color=126c79)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/latest)
[![Flutter CI](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/flutter_ci.yml)
[![Release APK](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/release_apk.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/release_apk.yml)
[![iOS TestFlight](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/ios_testflight.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/ios_testflight.yml)
[![Deploy Web Portal](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/deploy_web.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/deploy_web.yml)
[![Flask Pilot Check](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/python_check.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/python_check.yml)
[![Offline First](https://img.shields.io/badge/Storage-Offline--First%20SQLite%20%2B%20D1-15803d)](docs/ARCHITECTURE.md)
[![Bilingual](https://img.shields.io/badge/Language-English%20%7C%20%E0%B0%A4%E0%B1%86%E0%B0%B2%E0%B1%81%E0%B0%97%E0%B1%81-d97706)](rsk_fmis_android/lib/l10n/app_strings.dart)
[![App Store ASO](https://img.shields.io/badge/iOS-TestFlight%20Ready%20%26%20ASO-0B2D5C)](docs/APP_STORE_LISTING.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Unified fodder monitoring toolkit designed for **348 Rythu Seva Kendras (RSKs)** across **Sri Sathya Sai District, Andhra Pradesh** — combining an offline-first **Flutter Android app**, an installable **PWA Web Portal** on **Cloudflare Workers + D1** (₹0/month free tier), a legacy **Flask + SQLite web pilot**, and the **Excel master workbook template**.

> [!IMPORTANT]
> **Pilot Status & Data Disclaimer**
> All software in this repository is a **working pilot**, not production-authorized government software. No official list of 348 RSKs, farmer personal data, or live government records are included. Demo accounts and pre-seeded villages use clearly labeled **synthetic sample data**.

---

## Live Web Portal & Android App

- **Web App (Installable PWA) & Shared API:** [https://sss-rsk-fmis.sss-collector-peshi.workers.dev](https://sss-rsk-fmis.sss-collector-peshi.workers.dev) *(Cloudflare Workers + D1 `sss-rsk-fmis-db`)*
- **iOS TestFlight & App Store Listing:** Full `ios/` project scaffolded (`CFBundleDisplayName: RSK-FMIS`, `ITSAppUsesNonExemptEncryption=false`, 1024×1024 RGB AppIcon set), automated `macos-latest` workflow ([`ios_testflight.yml`](.github/workflows/ios_testflight.yml)), and ASO-validated metadata + screenshots plan in [`docs/APP_STORE_LISTING.md`](docs/APP_STORE_LISTING.md). *(Simulator execution and TestFlight upload require macOS/Xcode or the GitHub Actions macOS runner + Apple Developer Program.)*
- **Latest Android APK:** [GitHub Releases (latest)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/latest)
- **What's new in `v1.3.0+4`:** True **two-way offline sync** (push `pending_sync` via batch `/api/reports/sync` + pull web-created/verified reports without overwriting local unsynced edits), **live health & pending-sync indicators**, **SHA-256 checksum & force-update support** in the auto-updater, **installable EN/Telugu PWA** with Admin User Management & Audit Log viewer, and automated **₹0 free-tier CI/CD**.
- **Install Android APK:** Download the `.apk` from Releases, open it on an Android phone, and allow *Install unknown apps* if prompted. *(Pilot tags use debug signing unless release keystore secrets are configured — see [`docs/PRODUCTION_GUIDE.md`](docs/PRODUCTION_GUIDE.md).)*

> [!TIP]
> **Install the Web Portal as a Desktop / Android App (PWA)**
> Open [`https://sss-rsk-fmis.sss-collector-peshi.workers.dev`](https://sss-rsk-fmis.sss-collector-peshi.workers.dev) in Chrome or Edge and tap **Install App** (address bar icon on desktop, or **⋮ → Install app / Add to Home screen** on Android). The service worker caches the app shell and logos for fast launches while never caching `/api/*` auth responses.

---

## Two-Way Sync Architecture

```mermaid
flowchart LR
    subgraph Field["Field Officers (Offline-First)"]
        APP["Android App (v1.3.0+4)\nLocal SQLite · pending_sync"]
    end

    subgraph Cloud["₹0 Free-Tier Cloud (Cloudflare)"]
        API["Cloudflare Worker\nsss-rsk-fmis (/api/*)"]
        D1[("Cloudflare D1\nsss-rsk-fmis-db")]
    end

    subgraph Office["Mandal Verifiers & District Admin"]
        PWA["Installable Web Portal (PWA)\nEN / తెలుగు · Admin & APK"]
        XL["Excel Workbook\n(49-col CSV Export / 348 RSK Import)"]
    end

    subgraph CI["₹0 Free-Tier CI/CD (GitHub)"]
        GHA["GitHub Actions\nrelease_apk.yml · deploy_web.yml"]
        REL["GitHub Releases\n.apk + .sha256"]
    end

    APP -->|"Push batch (client_uuid)\nPOST /api/reports/sync"| API
    API -->|"Pull newer / verified reports\nGET /api/reports"| APP
    API <--> D1
    PWA <-->|"HTTPS JSON API\n(Bearer / Google OAuth)"| API
    PWA -->|"Export 49-col CSV"| XL
    XL -.->|"Import 348 RSK CSV"| PWA
    GHA -->|"Auto-build on v* tag"| REL
    REL -.->|"Paste URL + SHA-256 in Admin & APK"| PWA
    API -->|"GET /api/version\n(auto-update prompt)"| APP
```

---

## v1.3.0 Automated Release & Auto-Update Flow

1. **Bump version** in `rsk_fmis_android/pubspec.yaml` (e.g., `version: 1.3.0+4`).
2. **Tag & push:**
   ```bash
   git tag v1.3.0-pilot
   git push origin main --tags
   ```
3. **GitHub Actions** ([`release_apk.yml`](.github/workflows/release_apk.yml)) runs `dart analyze --fatal-infos`, `flutter test`, builds `flutter build apk --release`, computes its SHA-256 checksum, and uploads `SSS-RSK-FMIS-v1.3.0-pilot.apk` + `.sha256` to the GitHub Release (using optional keystore secrets with clean debug fallback for pilot tags).
4. **Broadcast update:** Open **Web Portal → Admin & APK**, paste the Release Download URL and SHA-256 checksum (both printed in the Action summary), and save. Every installed Android device checks `GET /api/version` and prompts officers to update.

See [`docs/PRODUCTION_GUIDE.md`](docs/PRODUCTION_GUIDE.md) for the complete ₹0 free-tier setup (Cloudflare quotas, 5-minute Google Sign-In activation, release keystore generation, D1 backups, and the 348 RSK CSV rollout).

---

## Repository Structure

| Path | Description |
| --- | --- |
| [`rsk_fmis_android/`](rsk_fmis_android/) | Offline-first **Flutter Android app** (`v1.3.0+4`: 37-question form, RBAC, two-way D1 sync, auto-updater with SHA-256, EN/Telugu toggle, CSV import/export) |
| [`web_portal/`](web_portal/) | **Cloudflare Workers + D1 API & installable PWA** (`src/worker.js`, `migrations/`, `public/`, `tests/`) |
| [`SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis/`](SSS_RSK_FMIS_Web_App_Prototype%20(1)/rsk_fmis/) | Legacy **Flask + SQLite web pilot** (`app.py`) kept for local prototyping |
| [`SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx`](SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx) | 7-sheet **Excel template** (`DISTRICT DASHBOARD`, `START HERE`, `FORM QUESTIONS`, `FORM RESPONSES`, `CALCULATED`, `RSK MASTER`, `MANDAL SUMMARY`) |
| [`.github/workflows/`](.github/workflows/) | Automated CI/CD: [`flutter_ci.yml`](.github/workflows/flutter_ci.yml), [`release_apk.yml`](.github/workflows/release_apk.yml), [`deploy_web.yml`](.github/workflows/deploy_web.yml), [`python_check.yml`](.github/workflows/python_check.yml) |
| [`docs/PRODUCTION_GUIDE.md`](docs/PRODUCTION_GUIDE.md) | Complete ₹0 free-tier ops manual: quotas, Google OAuth, keystore signing, APK auto-update loop, D1 backups & 348 RSK rollout |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | SQLite schema, RBAC scoping, report workflow state diagram, and sync design |
| [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md) | Complete specification of all 37 form inputs + 11 calculated/audit CSV columns |
| [`docs/rsk_master_template.csv`](docs/rsk_master_template.csv) | Ready-to-populate CSV template for importing official RSK/village mappings |

---

## Core Domain Rules

| Rule | Formula / Behavior |
| --- | --- |
| Separate Fodder Types | **Dry** and **Green** fodder are never combined into a single total |
| 30-Day Gap | `available − required` (negative = deficit) |
| District / Mandal Deficit | Sum of local village deficits (`max(0, required − available)`); surpluses do not hide shortages |
| Future Production | `individual + community + tank-bed` expected MT — **excluded** from current physical stock |
| Seed Balance | `seed_received_kg − seed_distributed_kg` |
| Empty Troughs & Fill % | `max(0, total − with_water)` · `with_water / total × 100` |
| `DEFICIT` Flag | Dry deficit > 0 **or** Green deficit > 0 |
| `CRITICAL <50%` Flag | Dry or Green available < 50% of 30-day requirement |
| `REVIEW` Data Check | `with_water > total`, `repair > total`, `seed_distributed > seed_received`, or `tank_sown > tank_proposed` |
| Privacy | No individual farmer names or phone numbers are collected in baseline reports |

---

## Pilot Demo Credentials (Synthetic Data)

| Role | Username | Password | Scope |
| --- | --- | --- | --- |
| District Admin | `admin` | `PilotAdmin#2026` | All 6 sample mandals (10 villages) |
| Mandal Verifier | `mandal_ptp` | `PilotMandal#2026` | Puttaparthi mandal |
| Field / RSK Officer | `field_ptp01` | `PilotField#2026` | `RSK-PTP-01` |

---

## Local Development

### Flutter Android App

```bash
cd rsk_fmis_android
flutter pub get
dart analyze
flutter test
flutter build apk --release
```

Output APK: `rsk_fmis_android/build/app/outputs/flutter-apk/app-release.apk`

> **Windows note:** Use `dart analyze` instead of `flutter analyze` if your Flutter SDK path triggers the Windows 260-character path limit.

### Cloudflare Worker & Web Portal

```bash
node -c web_portal/src/worker.js
node --test web_portal/tests/*.test.mjs
cd web_portal
npx wrangler d1 migrations apply sss-rsk-fmis-db --local
npx wrangler dev
```

### Flask Web Pilot (Legacy)

```bash
cd "SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis"
python -m venv .venv
source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
export ADMIN_PASSWORD='replace-with-a-long-unique-password'
export SECRET_KEY='replace-with-a-long-random-secret'
python app.py
```

---

## Documentation & Governance

- [Production Guide (₹0 Free-Tier)](docs/PRODUCTION_GUIDE.md) · [Architecture & Schema](docs/ARCHITECTURE.md) · [Data Dictionary](docs/DATA_DICTIONARY.md) · [RSK CSV Template](docs/rsk_master_template.csv)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security Policy](SECURITY.md) · [MIT License](LICENSE)

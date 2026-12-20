# Sri Sathya Sai District — RSK Fodder Management (FMIS)

[![Latest Release](https://img.shields.io/github/v/release/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management?label=Android%20APK&color=126c79)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/latest)
[![Flutter CI](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/actions/workflows/flutter_ci.yml)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web%20Pilot-163d55)](rsk_fmis_android)
[![Offline First](https://img.shields.io/badge/Storage-Offline--First%20SQLite-15803d)](docs/ARCHITECTURE.md)
[![Bilingual](https://img.shields.io/badge/Language-English%20%7C%20%E0%B0%A4%E0%B1%86%E0%B0%B2%E0%B1%81%E0%B0%97%E0%B1%81-d97706)](rsk_fmis_android/lib/l10n/app_strings.dart)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Unified fodder monitoring toolkit designed for **348 Rythu Seva Kendras (RSKs)** across **Sri Sathya Sai District, Andhra Pradesh** — combining an offline-first **Flutter Android app**, a **Flask + SQLite web pilot**, and the **Excel master workbook template**.

> [!IMPORTANT]
> **Pilot Status & Data Disclaimer**
> All software in this repository is a **working pilot**, not production-authorized government software. No official list of 348 RSKs, farmer personal data, or live government records are included. Demo accounts and pre-seeded villages use clearly labeled **synthetic sample data**.

---

## Live Web Portal & Android App

- **Web App & Shared API:** [https://sss-rsk-fmis.sss-collector-peshi.workers.dev](https://sss-rsk-fmis.sss-collector-peshi.workers.dev) *(Cloudflare Workers + D1 `sss-rsk-fmis-db`)*
- **Latest Android APK:** [SSS-RSK-FMIS-v1.2.0-pilot.apk (54.5 MB)](https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/latest)
- **What's new in `v1.2.0-pilot`:** In-app **auto-update checker** (`/api/version` + GitHub Releases fallback), **one-tap Cloud Sync** with the shared Cloudflare D1 database, **Open web portal** shortcut, and **Google Sign-In** ready on both Web and Android (activates once `GOOGLE_CLIENT_ID` is set on the Worker).
- **Install:** Copy the APK to an Android device, tap the file, and allow *Install unknown apps* if prompted. Signed with a debug keystore for pilot evaluation only.

---

## System Overview

```mermaid
flowchart LR
    VAA["Field Officer (VAA / VAHA)"] --> APP["Android App (Offline SQLite)"]
    APP -->|"Submit report (YYYY-MM)"| MV["Mandal Verifier"]
    MV -->|"Verify or Return"| DA["District Admin Dashboard"]
    DA -->|"49-col Excel CSV"| XL["District / Mandal Workbook"]
    DA -.->|"Import 348 RSKs CSV"| APP
    APP -.->|"Future HTTPS API"| SRV["Production Backend"]
```

---

## Repository Structure

| Path | Description |
| --- | --- |
| [`rsk_fmis_android/`](rsk_fmis_android/) | Offline-first **Flutter Android app** (37-question form, RBAC, live calculations, EN/Telugu toggle, CSV import/export) |
| [`SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis/`](SSS_RSK_FMIS_Web_App_Prototype%20(1)/rsk_fmis/) | **Flask + SQLite web pilot** (`app.py`) with role-scoped entry, mandal verification, and CSV export |
| [`SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx`](SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx) | 7-sheet **Excel template** (`DISTRICT DASHBOARD`, `START HERE`, `FORM QUESTIONS`, `FORM RESPONSES`, `CALCULATED`, `RSK MASTER`, `MANDAL SUMMARY`) |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | SQLite schema, RBAC scoping, report workflow state diagram, and future sync design |
| [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md) | Complete specification of all 37 form inputs + 11 calculated/audit CSV columns |
| [`docs/rsk_master_template.csv`](docs/rsk_master_template.csv) | Ready-to-populate CSV template for importing official RSK/village mappings |

---

## Key Features (Android App)

- **Offline-first SQLite** (`sss_rsk_fmis.db`) — reliable village data entry with zero mobile network dependency.
- **Role-Based Access Control (RBAC)** — `admin` (district), `mandal` (assigned mandal), and `field` (assigned RSK).
- **Complete 37-Question Guided Form (Sections A–G)** — Identity, Livestock, Fodder (30-day stock), Cultivation (future production), Seed, Water Troughs, and Drought & Remarks.
- **Live Sticky Calculation Strip** — instant Dry gap, Green gap, Empty troughs, and `OK` / `DEFICIT` / `CRITICAL` / `REVIEW` flags while typing.
- **Verification Workflow** — `Draft → Submitted → Verified / Needs Revision` with revision notes (verified records locked for Field users).
- **Bilingual UI (English & తెలుగు)** — instant toggle across login, navigation, dashboard, reports, form headers, and settings.
- **Excel Interoperability** — 49-column CSV export matching `FORM RESPONSES` + audit fields (shared via Android Share Sheet), plus header-aware `RSK MASTER` CSV import.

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

### Flask Web Pilot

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

## Production Rollout Checklist

1. Import the verified official **348 RSK Master CSV** using [`docs/rsk_master_template.csv`](docs/rsk_master_template.csv) and clear synthetic sample reports.
2. Obtain Animal Husbandry / Agriculture / District Administration approvals, security review, and hosting authorization.
3. Deploy an approved **HTTPS backend** (managed PostgreSQL, backups, monitored logs, MFA/lockout, CSRF, audit logs, and secret management).
4. Replace debug APK signing with a secured production release keystore.
5. Conduct a 10-RSK field pilot and reconcile digital entries against physical registers before district-wide rollout.

---

## Documentation & Governance

- [Architecture & Schema](docs/ARCHITECTURE.md) · [Data Dictionary](docs/DATA_DICTIONARY.md) · [RSK CSV Template](docs/rsk_master_template.csv)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security Policy](SECURITY.md) · [MIT License](LICENSE)

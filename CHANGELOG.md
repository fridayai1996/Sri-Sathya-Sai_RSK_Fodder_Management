# Changelog

All notable changes to the **SSS RSK Fodder Management (FMIS)** project are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0-pilot] - 2026-12-20

### Added
- **Flutter Android App (`rsk_fmis_android/`)**:
  - Offline-first SQLite database (`sss_rsk_fmis.db`) with audit log table.
  - Role-based access control (`admin`, `mandal`, `field`) using salted SHA-256 local pilot auth.
  - Complete 37-question guided form across Sections A–G with live sticky calculation strip.
  - Strict separation of Dry and Green 30-day fodder stock, and expected future production excluded from current stock.
  - Automatic `DEFICIT`, `CRITICAL <50%`, and Excel `REVIEW` data-quality flags.
  - Report workflow: `Draft → Submitted → Verified / Needs Revision` with revision notes and Field edit lock after verification.
  - Bilingual English and Telugu (`తెలుగు`) UI toggle persisted via `SharedPreferences`.
  - 49-column Excel-compatible CSV export via Android Share Sheet and header-aware `RSK MASTER` CSV import.
  - Mandal Summary view with drill-down filtering and District Administration screens (villages, users, clear sample reports).
  - Unit and widget test suite (7/7 passing) and verified release APK (`app-release.apk`, 50.94 MB).
- **Excel Template**: 7-sheet workbook (`SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx`).
- **Flask Web Pilot**: `app.py` with role-scoped reporting, verification, CSV export, and admin forms.
- **Documentation & CI**: Architecture, Data Dictionary, RSK CSV template, GitHub Actions CI, and governance files.

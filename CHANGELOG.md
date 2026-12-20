# Changelog

All notable changes to the **SSS RSK Fodder Management (FMIS)** project are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.2.0-pilot] - 2026-12-20

### Added
- **Unified Web Portal & Shared Cloud Database (`web_portal/`)**:
  - Deployed live Cloudflare Worker + D1 database (`sss-rsk-fmis-db`) at `https://sss-rsk-fmis.sss-collector-peshi.workers.dev`.
  - Complete REST API (`/api/config`, `/api/version`, `/api/auth/login`, `/api/auth/google`, `/api/dashboard`, `/api/villages`, `/api/villages/import`, `/api/reports`, `/api/reports/:id/verify`, `/api/reports/:id/return`, `/api/releases`, `/api/export/csv`).
  - Branded web portal matching the Android design system with 37-field report entry, Mandal Summary, RSK CSV bulk import, 49-col Excel export, and APK release manager.
- **In-App Auto-Update (`rsk_fmis_android/lib/services/update_service.dart`)**:
  - Silent startup check + manual **More → Check for app updates** querying `/api/version` with GitHub Releases fallback and semver comparison.
- **Cloud Sync (`rsk_fmis_android/lib/services/cloud_sync_service.dart`)**:
  - Preserves 100% offline-first SQLite while adding one-tap sync with the shared D1 database (`client_uuid` idempotent upsert).
- **Google Sign-In Option**:
  - Wired on both Web (Google Identity Services) and Android (`google_sign_in 7.2.0`) with real server-side ID token verification on `/api/auth/google` (activates as soon as `GOOGLE_CLIENT_ID` is set on the Worker).

## [1.1.0-pilot] - 2026-12-20

### Changed
- **Complete Sri Sathya Sai District Government UI Redesign** (`rsk_fmis_android/`):
  - Integrated official **Government of Andhra Pradesh emblem** (`ap_govt_logo.png`) and **Sri Sathya Sai District logo** (`sss_district_logo.jpg`) across the top brand bar, login screen, and government footer.
  - Added bespoke Rayalaseema fodder landscape hero (`dashboard_hero.jpg`) and airy login background (`login_bg.jpg`).
  - Redesigned **Brand Palette & Tokens** (`AppColors` — deep Navy `#0B2D5C`, sunlight-safe WCAG AA Saffron-Orange `#B54B06`, ice-blue canvas `#F2F6FA`, soft tinted status cards).
  - **Dashboard**: hero banner with dark readable scrim, overlapping scope/month card, 3-up `Adequate` / `Deficit` / `Critical` snapshot row, 2×3 quick action tiles, separate Dry/Green 30-day progress bars, alert badge unified across bell & bottom nav.
  - **Reports**: segmented `All reports | Pending` tabs, 4-step horizontal workflow stepper (`Draft → Submitted → Review → Verified`), colored left accent strip, aligned `Alerts` / `Adequate` filters, and filtered empty states with `Clear filters`.
  - **Report Form**: branded mini-header, light-blue Village/RSK + calendar context card, icon-labeled `UnitInputField` with integrated unit pills (`MT`, `kg`, `ac`, `head`, `no.`), responsive single-column collapse on narrow/scaled screens, `readOnly` outdoor-readable locked fields, and `Submit report →` CTA.
  - **Bottom Navigation**: crisp top orange indicator bar with live alert badge.
- **Design Division Multi-Agent Review Sign-Off** (all 3 approved):
  - Visual & Color Critic: `Approve` (0 HIGH / 0 MEDIUM)
  - UX Writer & Copy Critic: `Approve` (0 HIGH blockers)
  - Accessibility & Usability Auditor: `Approve` (0 HIGH / 0 MEDIUM; 48dp touch targets, TalkBack semantics, 320px @ 1.35x text-scale test passing).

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

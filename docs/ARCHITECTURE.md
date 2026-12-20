# Architecture — SSS RSK FMIS

## Design Goals

1. **Offline-first for rural field work:** VAA/VAHA officers across Sri Sathya Sai District can create, save drafts, and submit reports without internet access.
2. **Exact spreadsheet interoperability:** Exports match the 38-column `FORM RESPONSES` sheet order plus 11 calculated/workflow audit columns.
3. **Strict domain invariants:** Separate Dry & Green fodder stocks, exclude future expected production from physical stock, and sum local deficits rather than netting surpluses across villages.
4. **Role-scoped clarity:** Same app serves Field/RSK Officers, Mandal Verifiers, and District Administrators.

## Android App Module Layout (`rsk_fmis_android/lib/`)

| Layer | Files | Responsibility |
| --- | --- | --- |
| Models | `user.dart`, `village.dart`, `fodder_report.dart`, `summary.dart` | Immutable domain types, Excel `CALCULATED` formulas, `DEFICIT`/`CRITICAL`/`REVIEW` rules, Mandal & District aggregation |
| Data | `fmis_database.dart`, `password_hasher.dart`, `csv_service.dart`, `seed_data.dart`, `app_state.dart` | SQLite schema & migrations, RBAC queries, audit logging, salted SHA-256 auth, RFC 4180 CSV parser/exporter, `ChangeNotifier` state |
| Localization | `l10n/app_strings.dart` | Bilingual English and Telugu (`తెలుగు`) labels |
| Theme & Widgets | `theme/app_theme.dart`, `widgets/common_widgets.dart`, `widgets/fodder_bar_chart.dart` | Material 3 theme, status badges, KPI cards, separate Dry/Green comparison bars |
| Screens | `login_screen.dart`, `home_shell.dart`, `dashboard_screen.dart`, `reports_screen.dart`, `report_form_screen.dart`, `mandal_summary_screen.dart`, `admin_more_screen.dart`, `village_admin_screen.dart`, `user_admin_screen.dart` | 4-tab role-scoped shell and 7-section guided data entry form |

## Local SQLite Schema (`sss_rsk_fmis.db`)

- **`users`**: `id`, `username` (UNIQUE), `display_name`, `password_hash`, `password_salt`, `role`, `mandal`, `rsk_code`, `active`.
- **`villages`**: `id`, `rsk_code`, `rsk_name`, `mandal`, `gp`, `village`, `active` — `UNIQUE(rsk_code, gp, village)`.
- **`reports`**: `id`, `client_uuid` (UNIQUE), `village_id` (FK → `villages`), `period` (`YYYY-MM`), all 37 form fields, `status`, `sync_status`, `review_note`, `created_by`, `verified_by`, `verified_at`, `updated_at` — `UNIQUE(village_id, period)`.
- **`audit_log`**: `id`, `report_id`, `actor`, `action`, `note`, `created_at`.

## Report Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> Submitted: Field / Admin submits
    Submitted --> Verified: Mandal / Admin verifies
    Submitted --> NeedsRevision: Mandal / Admin returns with note
    NeedsRevision --> Submitted: Field revises and resubmits
    Verified --> Verified: Locked for Field users (Admin can update)
```

## Future HTTPS Backend Sync Path

Each report already stores a stable `client_uuid` and `sync_status` (`local_only` / `pending_sync` / `synced`), and the **More → Optional Server Sync URL** setting persists the API base URL. When an approved district HTTPS API is deployed, sync can be added idempotently using `client_uuid` without altering local tables or form logic.

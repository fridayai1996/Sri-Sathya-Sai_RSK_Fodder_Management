# Sri Sathya Sai District — RSK Fodder Management (FMIS) Android App

Offline-first **Flutter Android pilot app** built from:
- `SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx` (all 37 form questions across 7 sections, `CALCULATED`, `MANDAL SUMMARY`, `DISTRICT DASHBOARD`, and `RSK MASTER` CSV format)
- `SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis/app.py` (role-based access control, `Submitted → Verified` workflow, preliminary `<50%` critical shortage flag, admin management)

> **Pilot notice:** This app uses local on-device SQLite with **clearly labeled synthetic sample data** (10 sample villages across 6 real Sri Sathya Sai District mandal names, 8 sample reports). No official 348 RSK list or live government data is included. Do not use as production-authorized government software without official approvals, HTTPS backend, and security audit.

## Key Features

- **Offline-first SQLite** (`sss_rsk_fmis.db`): Works with zero internet connectivity for VAA/VAHA field officers.
- **Role-Based Access Control (RBAC)**:
  - **District Admin** (`admin` / `PilotAdmin#2026`): Full district dashboard, Mandal summary, verify/return reports, manage villages & import RSK Master CSV, create users, clear sample reports.
  - **Mandal Verifier** (`mandal_ptp` / `PilotMandal#2026`): Scoped to Puttaparthi mandal; can verify or return reports with revision notes.
  - **Field / RSK Officer** (`field_ptp01` / `PilotField#2026`): Scoped to `RSK-PTP-01`; can save drafts, submit and edit reports until verified (locked once verified).
- **Complete 37-Question Guided Form (Sections A–G)**:
  - A. Identity (Village auto-fills Mandal, RSK code/name, GP; reporting month `YYYY-MM`, VAA & VAHA names)
  - B. Livestock (Cattle, Buffaloes, Sheep, Goats)
  - C. Fodder 30-day physical stock (Dry & Green kept **strictly separate**)
  - D. Cultivation (Individual, community, tank-bed — expected future production excluded from current stock)
  - E. Seed (Variety, received, distributed, additional required, farmers given seed)
  - F. Water troughs (Total, with water, repair, additional, drinking water shortage toggle)
  - G. Drought / El Niño measures, immediate fodder needed, remarks
- **Live Calculations & Flags**:
  - Sticky live header showing Dry gap, Green gap, Empty troughs, and `OK` / `DEFICIT` / `CRITICAL` / `REVIEW` status.
  - `DEFICIT` when dry or green deficit > 0.
  - `CRITICAL <50%` when dry or green available < 50% of 30-day requirement.
  - `REVIEW` when troughs with water > total, repair > total, seed distributed > received, or tank-bed sown > proposed.
  - No individual farmer names or phone numbers collected.
- **Bilingual English & Telugu (`తెలుగు`) toggle** across Login, Navigation, Dashboard, Reports, Form headers, and Settings.
- **Excel-Compatible CSV Export & Import**:
  - **Export**: All 38 exact `FORM RESPONSES` columns + 11 calculated/workflow audit columns (shared via Android Share Sheet).
  - **Import RSK Master CSV**: Header-aware import matching `RSK MASTER` columns: `RSK code, RSK name, Mandal, Gram Panchayat, Village, Active (Y/N)`.

## Commands

```bash
flutter pub get
dart analyze
flutter test
flutter build apk --release
```

Output APK location: `build/app/outputs/flutter-apk/app-release.apk`

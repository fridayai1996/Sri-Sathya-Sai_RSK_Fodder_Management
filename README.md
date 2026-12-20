# Sri Sathya Sai District — RSK Fodder Management (FMIS)

District-level fodder monitoring toolkit for **348 Rythu Seva Kendras (RSKs)** in Sri Sathya Sai District, Andhra Pradesh.

> **Pilot status:** All included prototypes use synthetic sample data or blank master templates. No official 348 RSK list or live government data is included.

## Repository Contents

1. **`SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx`**
   - 7-sheet workbook template (`DISTRICT DASHBOARD`, `START HERE`, `FORM QUESTIONS`, `FORM RESPONSES`, `CALCULATED`, `RSK MASTER`, `MANDAL SUMMARY`) covering 37 form questions across 7 sections.
2. **`SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis/`**
   - Flask + SQLite web pilot (`app.py`, `requirements.txt`, `README.md`) with role-scoped access (`admin`, `mandal`, `field`), `Submitted → Verified` workflow, and CSV export.
3. **`rsk_fmis_android/`**
   - Offline-first **Flutter Android app** implementing the full 37-question Excel schema, Flask RBAC/verification workflow, live calculations (`DEFICIT`, `CRITICAL <50%`, `REVIEW`), bilingual English & Telugu (`తెలుగు`) UI, Excel-compatible 49-column CSV export, and header-aware `RSK MASTER` CSV import.
   - See [rsk_fmis_android/README.md](rsk_fmis_android/README.md) for pilot demo logins, features, and build commands.

## Quick Verification (Android App)

```bash
cd rsk_fmis_android
flutter pub get
dart analyze
flutter test
flutter build apk --release
```

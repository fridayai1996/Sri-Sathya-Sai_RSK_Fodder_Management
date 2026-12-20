# Data Dictionary — SSS RSK FMIS

Exact alignment between `SSS_RSK_Fodder_Management_Forms_and_Dashboard.xlsx` (`FORM QUESTIONS` & `FORM RESPONSES`), `app.py`, and the Flutter Android app (`rsk_fmis_android/`).

## `RSK MASTER` Import CSV Columns

```csv
RSK code,RSK name,Mandal,Gram Panchayat,Village,Active (Y/N)
```

The Android importer detects headers automatically (case-insensitive) and accepts `Y` / `YES` / `1` / `TRUE` as active. See [`rsk_master_template.csv`](rsk_master_template.csv).

## `FORM RESPONSES` Export Columns (1–38)

| # | Section | Column Header | Type | Unit / Notes |
| --- | --- | --- | --- | --- |
| 1 | Meta | `Submission timestamp` | ISO-8601 | Last updated timestamp |
| 2 | A. Identity | `Reporting month` | `YYYY-MM` | One unique report per village per month |
| 3 | A. Identity | `Mandal` | Text | From village master |
| 4 | A. Identity | `RSK code` | Text | Unique RSK identifier |
| 5 | A. Identity | `RSK name` | Text | From village master |
| 6 | A. Identity | `Gram Panchayat` | Text | From village master |
| 7 | A. Identity | `Village` | Text | One village per report |
| 8 | A. Identity | `VAA name` | Text | Required |
| 9 | A. Identity | `VAHA name` | Text | Required |
| 10 | B. Livestock | `Cattle (number)` | Integer ≥ 0 | head |
| 11 | B. Livestock | `Buffaloes (number)` | Integer ≥ 0 | head |
| 12 | B. Livestock | `Sheep (number)` | Integer ≥ 0 | head |
| 13 | B. Livestock | `Goats (number)` | Integer ≥ 0 | head |
| 14 | C. Fodder | `Dry fodder available` | Decimal ≥ 0 | MT (physical stock now) |
| 15 | C. Fodder | `Green fodder available` | Decimal ≥ 0 | MT (physical stock now) |
| 16 | C. Fodder | `Dry fodder required in 30 days` | Decimal ≥ 0 | MT |
| 17 | C. Fodder | `Green fodder required in 30 days` | Decimal ≥ 0 | MT |
| 18 | D. Cultivation | `Individual farmers growing fodder` | Integer ≥ 0 | farmers |
| 19 | D. Cultivation | `Individual fodder area sown` | Decimal ≥ 0 | acres |
| 20 | D. Cultivation | `Expected individual fodder production` | Decimal ≥ 0 | MT (future; excluded from stock) |
| 21 | D. Cultivation | `Community fodder area sown` | Decimal ≥ 0 | acres |
| 22 | D. Cultivation | `Expected community production` | Decimal ≥ 0 | MT (future) |
| 23 | D. Cultivation | `Tank-bed/community land proposed` | Decimal ≥ 0 | acres (proposed only) |
| 24 | D. Cultivation | `Area actually sown on proposed land` | Decimal ≥ 0 | acres (subset of proposed) |
| 25 | D. Cultivation | `Expected tank-bed production` | Decimal ≥ 0 | MT (from sown area only) |
| 26 | E. Seed | `Seed variety required` | Enum | SSG, Co-4/Napier, Sorghum, Maize, Stylo, Cowpea, Other |
| 27 | E. Seed | `Seed received` | Decimal ≥ 0 | kg |
| 28 | E. Seed | `Seed distributed` | Decimal ≥ 0 | kg |
| 29 | E. Seed | `Additional seed required` | Decimal ≥ 0 | kg |
| 30 | E. Seed | `Farmers given seed` | Integer ≥ 0 | farmers (no names/phones) |
| 31 | F. Water | `Total livestock water troughs` | Integer ≥ 0 | troughs |
| 32 | F. Water | `Troughs with water` | Integer ≥ 0 | troughs |
| 33 | F. Water | `Troughs needing repair` | Integer ≥ 0 | troughs (may overlap empty) |
| 34 | F. Water | `Additional troughs required` | Integer ≥ 0 | troughs |
| 35 | F. Water | `Livestock drinking water shortage` | Yes/No | Toggle |
| 36 | G. Drought | `Drought/El Nino measures taken` | Enum | Action taken |
| 37 | G. Drought | `Additional fodder needed immediately` | Decimal ≥ 0 | MT |
| 38 | G. Drought | `Remarks / urgent issues` | Text | Optional; no PII |

## Calculated & Workflow Audit Columns (39–49)

| # | Column Header | Formula / Rule |
| --- | --- | --- |
| 39 | `Dry deficit MT` | `max(0, dry_required − dry_available)` |
| 40 | `Green deficit MT` | `max(0, green_required − green_available)` |
| 41 | `Expected production MT` | `ind_expected + comm_expected + tank_expected` |
| 42 | `Seed balance kg` | `seed_received − seed_distributed` |
| 43 | `Troughs empty` | `max(0, trough_total − trough_water)` |
| 44 | `Water fill %` | `(trough_water / trough_total) × 100` (blank if total is 0) |
| 45 | `Deficit flag` | `DEFICIT` if dry or green deficit > 0, else `OK` |
| 46 | `Critical (<50%)` | `YES` if dry or green available < 50% of 30-day requirement |
| 47 | `Data check` | `REVIEW` if any validation anomaly triggered, else `OK` |
| 48 | `Status` | `Draft`, `Submitted`, `Verified`, or `Needs Revision` |
| 49 | `Verified by` | Verifier username (blank if unverified) |

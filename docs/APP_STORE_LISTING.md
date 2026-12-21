# RSK-FMIS — Apple App Store Listing & ASO Package

**App:** Sri Sathya Sai District RSK Fodder Management Information System (`in.gov.ap.sss.rskFmisApp`)  
**Target Release:** `v1.3.0` (Build `4`)  
**Primary Category:** **Utilities** (Secondary: **Business**)  
**Age Rating:** `4+` (no UGC, no ads, no gambling, no sensitive content)  
**Price:** Free (Government civic operations tool — zero in-app purchases)  
**Languages:** English (`en-US`), Telugu (`te`)  

> **Compliance Notice (Apple Review Guideline 5.2.1 & 5.1.1):** Apps representing a government entity must be submitted from the official government Apple Developer account (or accompanied by a formal Letter of Authorization from the District Administration). Replace all synthetic pilot accounts & seed villages with official district data before public App Store submission, and publish a hosted Privacy Policy URL.

---

## 1. ASO Metadata (Character-Limit Validated)

| Field | Copy | Length | Limit | Status |
|---|---|---|---|---|
| **App Name** | `RSK-FMIS: Fodder & Livestock` | 28 | 30 | Valid |
| **Subtitle** | `Offline Village Stock & Alerts` | 30 | 30 | Valid |
| **Keywords** | `rythu,seva,kendra,district,drought,cattle,buffalo,sheep,goat,trough,seed,green,dry,mandal,andhra,csv` | 100 | 100 | Valid |
| **Bundle ID** | `in.gov.ap.sss.rskFmisApp` | — | — | Unique |
| **Primary Category** | Utilities | — | — | Optimal for field utilities |
| **Secondary Category** | Business | — | — | District ops reporting |

### ASO Keyword Audit
- **Zero word duplication** between Name (`RSK`, `FMIS`, `Fodder`, `Livestock`), Subtitle (`Offline`, `Village`, `Stock`, `Alerts`), and Keywords (maximizes Apple's indexed search token pool).
- **No spaces after commas** in the Keywords field (saves 15 wasted characters).
- **No competitor/trademarked terms**, no `free`, no `app`, no category words (`utilities`, `business`).
- **High-intent regional & domain coverage:** Targets Andhra Pradesh field officers (`rythu`, `seva`, `kendra`, `mandal`, `andhra`, `district`), domain tasks (`drought`, `trough`, `seed`, `green`, `dry`, `csv`), and animal husbandry (`cattle`, `buffalo`, `sheep`, `goat`).
- **Telugu Localization (`te` Metadata):**
  - **Name (Telugu):** `RSK-FMIS: పశుగ్రాసం` (20 chars ≤ 30)
  - **Subtitle (Telugu):** `ఆఫ్‌లైన్ గ్రామ నిల్వ హెచ్చరిక` (29 chars ≤ 30)

---

## 2. Promotional Text (`151 / 170` chars)

```text
Offline-first fodder, seed, and livestock water trough monitoring for Sri Sathya Sai District RSKs. Bilingual English & Telugu with instant cloud sync.
```

---

## 3. App Store Description (`≤ 4,000` chars)

```text
RSK-FMIS is the field monitoring and district reporting app for Sri Sathya Sai District's Rythu Seva Kendras (RSKs), Andhra Pradesh. Built for low-connectivity rural field work, it lets VAA/VAHA field staff capture accurate 30-day fodder stock, cultivation, seed distribution, and livestock drinking water trough counts offline—then sync straight to the central district dashboard when back online.

WHY RSK-FMIS?
• Offline-First Field Entry: Complete the full 37-field monthly village form even with zero mobile signal. Reports save safely on-device in SQLite and sync automatically in batches when connectivity returns.
• Accurate Fodder Accounting: Dry fodder and green fodder are tracked separately—never netted across villages or inflated with expected future production.
• Instant Shortage & Data Checks: Real-time sticky calculations flag DEFICIT, CRITICAL (<50%), empty water troughs, and Excel-compatible REVIEW anomalies before submission.
• Role-Based Verification Workflow: Supports District Admin, Mandal Verifier, and Field/RSK roles with Draft → Submitted → Verified / Needs Revision status tracking and locked verified records.
• Bilingual English & Telugu: Switch between English and తెలుగు on any screen, including login, dashboard, filters, and all 37 form fields.
• District Command Center Sync: Two-way UTC-normalized sync with the web portal ensures verified reports, pending villages, and Mandal summaries match everywhere.
• Excel-Ready Export & Import: Export 49-column CSV reports (compatible with the district workbook) and import RSK master village lists.
• Privacy-First by Design: Zero ads, zero tracking, and zero individual farmer names or phone numbers collected.

BUILT FOR RURAL OPERATIONS
Designed with sunlight-readable WCAG 2.2 AA contrast (Deep Navy & Saffron-Orange), large 48dp touch targets, and clear status badges so field officers can submit faster under bright outdoor conditions.

PILOT & ACCESS NOTICE
This build is provided for authorized Sri Sathya Sai District RSK pilot operations. Sign in with your district-issued credentials or authorized Google account.
```

---

## 4. What's New (`v1.3.0`, `≤ 4,000` chars)

```text
• Two-way cloud sync with batch idempotent uploads and live pending-sync count badge.
• Mandal & Admin offline Verified / Needs Revision sync support with UTC timestamps.
• Live cloud API health indicator in Settings & More.
• SHA-256 checksum transparency and force-update safety in the in-app updater.
• New official RSK-FMIS app icon and full iOS TestFlight readiness.
```

---

## 5. Screenshots Plan (6 Frames — Conversion Sequence)

Target sizes:
- **iPhone 6.9" / 6.7":** `1320 × 2868` px (or `1290 × 2796` px) — Portrait PNG, RGB (no alpha)
- **iPad 13":** `2064 × 2752` px (if universal iPad screenshots enabled)

| Frame | Role | Visual / Screen | Headline Overlay (Top, Navy/White) | Sub-caption |
|---|---|---|---|---|
| **1 (Hero)** | Immediate value prop | Home Dashboard (3-up Adequate/Deficit/Critical cards + Quick Actions + hero banner) | **Track District Fodder in Real Time** | 348 RSKs • Offline-First • EN & తెలుగు |
| **2 (Core Entry)** | Primary daily workflow | 37-Field Report Form with sticky live calculation bar & `CRITICAL <50%` badge | **37-Field Entry With Live Checks** | Dry & green fodder tracked separately |
| **3 (Offline Sync)** | Differentiator | Settings / More showing `Online · D1 OK` + `Sync with cloud · 2 pending` | **Works Offline, Syncs Anywhere** | Safe on-device SQLite + two-way D1 sync |
| **4 (Workflow)** | Verification trust | Reports list showing `Verified`, `Needs Revision`, `REVIEW` & stepper | **Mandal Verification Workflow** | Draft → Submitted → Verified lock |
| **5 (Bilingual)** | Regional adoption | Login or Dashboard toggled to **తెలుగు (Telugu)** | **Built in English & తెలుగు** | Designed for field staff outdoors |
| **6 (Command Center)** | Executive oversight | Split mockup: iPhone app + Web Portal Command Center (map + donut chart) | **One Live Database: App & Web** | Export 49-col Excel CSV in one tap |

### Localization Variant (`te`)
Duplicate frames 1–5 with the app switched to **తెలుగు** and localized Telugu headlines (same layout, crisp `Noto Sans Telugu` font).

### App Icon A/B Test Plan (Apple Product Page Optimization)
- **Control (v1.3.0):** Deep Navy gradient (`#0B2D5C` → `#071F42`) with Saffron-Orange sun arc, emerald fodder leaves, and water drop (zero text).
- **Variant B:** High-contrast white background with Navy + Saffron emblem (for bright App Store search results).
- **Variant C:** Vibrant emerald-to-navy agricultural gradient emphasizing fodder leaf prominently.
- **Primary KPI:** Search impression → product page tap-through rate (TTR) and install conversion rate (CVR).

---

## 6. App Store Review Checklist & Required URLs

- **Support URL:** `https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/issues` *(replace with official district helpdesk URL before public launch)*
- **Marketing URL:** `https://sss-rsk-fmis.sss-collector-peshi.workers.dev`
- **Privacy Policy URL:** Hosted static page stating zero farmer PII, zero third-party ad SDKs, session token & audit log retention *(required before TestFlight External Beta / App Store submission)*
- **App Review Demo Account:** Provide a **non-production pilot account** in App Store Connect Review Notes (with `PILOT_MODE=true` test villages only) so Apple reviewers can test sign-in, form creation, live calculations, bilingual toggle, and logout.
- **App Privacy Nutrition Label:**
  - *Contact Info (Email/Name):* Optional, App Functionality only (when signing in via Google/assigned account), **not linked to tracking**.
  - *User Content (Village Reports):* App Functionality, no personal farmer PII collected.
  - *Tracking / Advertising:* **None**.
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` set in `ios/Runner/Info.plist` (standard HTTPS/TLS only).

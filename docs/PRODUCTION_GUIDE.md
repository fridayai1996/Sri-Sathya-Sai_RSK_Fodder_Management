# Production Guide — Free-Tier Operations (₹0/month)

Complete operations manual for running **Sri Sathya Sai District — RSK Fodder Management (FMIS)** (`v1.3.0+4`) entirely on **₹0/month free tiers**: Cloudflare Workers, Cloudflare D1, GitHub Actions, GitHub Releases, and Google OAuth 2.0.

- **Live Web Portal & API:** <https://sss-rsk-fmis.sss-collector-peshi.workers.dev>
- **Cloudflare Worker Name:** `sss-rsk-fmis`
- **Cloudflare D1 Database:** `sss-rsk-fmis-db` (`72f4c416-2a58-410e-acf0-d2aabab074b7`)
- **Android Package ID:** `in.gov.ap.sss.rsk_fmis_app`
- **GitHub Repository:** `https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management`

---

## 1. Free-Tier Quotas & Cost Table

| Service | Role | Free-Tier Limits *(check vendor docs for updates)* | Expected 348-RSK Usage | Monthly Cost |
| --- | --- | --- | --- | --- |
| **Cloudflare Workers** | REST API + installable PWA Web Portal host | 100,000 requests/day, 10 ms CPU/invocation | ~5,000–15,000 req/day during monthly reporting | **₹0** |
| **Cloudflare D1** | Shared cloud SQLite database (`sss-rsk-fmis-db`) | 5M rows read/day, 100K rows written/day, 5 GB storage | ~348–1,500 report rows/month (< 5 MB/year) | **₹0** |
| **GitHub Actions** | Automated CI tests, Worker deploy & APK builds | Unlimited min/month on public repos (2,000 min/month private) | ~10–30 min/month | **₹0** |
| **GitHub Releases** | Versioned APK & `.sha256` checksum hosting | Free public release assets (up to 2 GB per file) | ~55 MB per APK release | **₹0** |
| **Google OAuth 2.0** | Optional verified officer Sign-In (`openid email profile`) | Free standard Google Identity Services | Optional SSO for district/mandal/field officers | **₹0** |

> [!TIP]
> Stay well inside D1 free quotas by querying dashboards scoped to a single reporting month (`?period=YYYY-MM`) and archiving exported SQL backups off-platform each month.

---

## 2. Five-Minute Google Sign-In Activation

Both the Web Portal (`POST /api/auth/google`) and Android app (`google_sign_in`) already verify real Google ID tokens against `env.GOOGLE_CLIENT_ID`. Sign-In activates automatically once the Worker secret is set.

### Step 1 — Configure OAuth Consent Screen
1. Open [Google Cloud Console](https://console.cloud.google.com/) and create or select a project (e.g., `sss-rsk-fmis`).
2. Go to **APIs & Services → OAuth consent screen**.
3. Select **External** (or **Internal** if all officers use Google Workspace accounts).
4. Set:
   - **App name:** `SSS RSK Fodder Management`
   - **Support email:** District IT / Collector Peshi mailbox
   - **Authorized domains:** `workers.dev`
5. Add non-sensitive scopes: `openid`, `email`, `profile` (no paid verification required).
6. While in *Testing*, add pilot officer emails under **Test users** (or publish to *In Production* for district-wide access).

### Step 2 — Create Web Application OAuth Client ID
1. Go to **APIs & Services → Credentials → + Create Credentials → OAuth client ID**.
2. Application type: **Web application** · Name: `SSS RSK FMIS Web`
3. **Authorized JavaScript origins** (exact match, no trailing slash):
   ```text
   https://sss-rsk-fmis.sss-collector-peshi.workers.dev
   ```
4. Click **Create** and copy the **Web Client ID** (`<id>.apps.googleusercontent.com`).

### Step 3 — Extract Android SHA-1 & Create Android OAuth Client ID
Run the matching `keytool` command for the keystore signing your APK:

```bash
# Pilot / debug keystore (Windows CMD / PowerShell)
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android

# Pilot / debug keystore (Linux / macOS)
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

# Production release keystore
keytool -list -v -keystore upload-keystore.jks -alias sss_rsk_fmis
```

1. In **Credentials → + Create Credentials → OAuth client ID**, choose **Android**.
2. **Package name:** `in.gov.ap.sss.rsk_fmis_app`
3. **SHA-1 certificate fingerprint:** paste the `SHA1:` value printed by `keytool`.
4. Click **Create**. *(Create separate Android entries for both debug and release SHA-1 if pilot and release builds coexist.)*

### Step 4 — Set `GOOGLE_CLIENT_ID` on the Cloudflare Worker
```bash
cd web_portal
npx wrangler secret put GOOGLE_CLIENT_ID
# Paste your Web Client ID (comma-separated Web,Android client IDs are also accepted)
```

Verify immediately:
```bash
curl -s https://sss-rsk-fmis.sss-collector-peshi.workers.dev/api/config
# Expected: "google_enabled": true, "google_client_id": "<id>.apps.googleusercontent.com"
```

> [!NOTE]
> Newly onboarded Google accounts start as least-privilege `field` users with **empty** `mandal` and `rsk_code` scope. A District Admin must assign their Mandal/RSK scope via **Admin & APK → User Management** (`PATCH /api/users/:id`) before they can view or submit reports.

---

## 3. Automated Web Portal & Worker CI/CD (`deploy_web.yml`)

The workflow [`.github/workflows/deploy_web.yml`](../.github/workflows/deploy_web.yml) runs on every push/PR touching `web_portal/**` (and manual `workflow_dispatch`):

1. Validates `web_portal/src/worker.js` (`node -c`), `wrangler.jsonc`, `public/manifest.json`, inline `<script>` blocks in `public/index.html`, `public/sw.js`, and all D1 SQL migrations (`web_portal/migrations/*.sql`) in order.
2. Runs unit tests via `node --test web_portal/tests/*.test.mjs`.
3. On pushes to `main` (and `workflow_dispatch` on `main`), deploys to Cloudflare Workers **only when `CLOUDFLARE_API_TOKEN` is set**. If the secret is not yet added, deployment is gracefully skipped with a notice so CI stays green.

### Enabling Automatic Cloudflare Deploys (Optional)
1. In Cloudflare Dashboard → **My Profile → API Tokens → Create Token** using the **Edit Cloudflare Workers** template (include **D1 Edit** if you want to trigger manual migration applies from Actions).
2. Add GitHub secrets under **Repo → Settings → Secrets and variables → Actions**:
   - `CLOUDFLARE_API_TOKEN` *(required for auto-deploy)*
   - `CLOUDFLARE_ACCOUNT_ID` *(recommended)*

### Manual Deploy & D1 Migrations
```bash
cd web_portal
npx wrangler login
npx wrangler d1 migrations apply sss-rsk-fmis-db --remote
npx wrangler deploy
```

> [!IMPORTANT]
> For safety, `deploy_web.yml` does **not** run remote D1 migrations automatically on code push. Apply new schema migrations manually first, or run `deploy_web.yml` via **Actions → Run workflow** with `apply_migrations: true`.

---

## 4. Android Release Keystore Generation & Signed APKs

Pilot builds fall back to the Android debug keystore. For district-wide production distribution, generate a dedicated offline release keystore so phones can update in place without uninstalling.

> [!CAUTION]
> **Never commit `*.jks`, `*.keystore`, or `key.properties` to Git.** Store encrypted offline copies of the keystore and passwords in an official district vault. Losing the release keystore prevents future in-place APK upgrades.

### Step 1 — Generate the Keystore (One-Time)
```bash
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -storetype JKS \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias sss_rsk_fmis
```

### Step 2 — Base64-Encode for GitHub Secrets
```bash
# Linux / macOS
base64 -w 0 upload-keystore.jks > upload-keystore.b64

# Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Content -NoNewline upload-keystore.b64
```

### Step 3 — Add GitHub Repository Secrets
Go to **Repo → Settings → Secrets and variables → Actions → New repository secret**:

| Secret Name | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Single-line Base64 output from `upload-keystore.b64` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password chosen in Step 1 |
| `ANDROID_KEY_ALIAS` | `sss_rsk_fmis` |
| `ANDROID_KEY_PASSWORD` | Key password chosen in Step 1 |

Delete `upload-keystore.b64` locally immediately after uploading the secret.

### Step 4 — Wire `key.properties` into Gradle
In `rsk_fmis_android/android/app/build.gradle.kts`, load `android/key.properties` when present (keeping debug fallback when absent so local dev continues to work):

```kotlin
import java.util.Properties

val keystoreProps = Properties()
val keystorePropsFile = rootProject.file("key.properties")
if (keystorePropsFile.exists()) {
    keystorePropsFile.inputStream().use { keystoreProps.load(it) }
}

android {
    signingConfigs {
        if (keystorePropsFile.exists()) {
            create("release") {
                storeFile = file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            signingConfig = if (keystorePropsFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}
```

*(Note: `file(...)` inside `android/app/build.gradle.kts` resolves relative to `android/app/`, matching `release_apk.yml`'s `android/app/upload-keystore.jks` with `storeFile=upload-keystore.jks`.)*

---

## 5. Automated APK Release & Auto-Update Loop

```mermaid
flowchart LR
    TAG["1. Push git tag v1.3.0-pilot"] --> GHA["2. GitHub Actions (release_apk.yml)"]
    GHA --> TEST["3. dart analyze + flutter test"]
    TEST --> BUILD["4. flutter build apk --release + SHA-256"]
    BUILD --> REL["5. GitHub Release (.apk + .sha256)"]
    REL --> ADM["6. Paste URL + SHA-256 in Admin & APK tab"]
    ADM --> D1["7. Stored in D1 app_releases"]
    D1 --> APP["8. Every installed phone checks /api/version & prompts update"]
```

### Release Steps (`v1.3.0-pilot` example)
1. **Verify version** in `rsk_fmis_android/pubspec.yaml` (e.g., `version: 1.3.0+4`).
2. **Tag and push:**
   ```bash
   git tag v1.3.0-pilot
   git push origin main --tags
   ```
3. **GitHub Actions** ([`release_apk.yml`](../.github/workflows/release_apk.yml)) runs automatically using built-in `GITHUB_TOKEN` (zero paid services):
   - Runs `dart analyze --fatal-infos` and `flutter test`.
   - Builds `flutter build apk --release` (uses release keystore secrets if configured; otherwise debug fallback with notice).
   - Computes `SSS-RSK-FMIS-v1.3.0-pilot.apk.sha256` and prints both **Download URL** and **SHA-256** in the workflow summary.
   - Uploads `SSS-RSK-FMIS-v1.3.0-pilot.apk` + `.sha256` to the GitHub Release and retains a 30-day workflow artifact.
4. **Publish to installed phones:** Open the Web Portal → **Admin & APK** tab (or `POST /api/releases`) and paste:
   - **Version:** `1.3.0` · **Build Number:** `4`
   - **Download URL:** `https://github.com/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/download/v1.3.0-pilot/SSS-RSK-FMIS-v1.3.0-pilot.apk`
   - **SHA-256:** exact 64-character checksum from the workflow summary or `.sha256` file
   - **Force Update:** `false` (set `true` only for critical blocking upgrades)
5. Every installed Android phone checks `GET /api/version` (falling back to GitHub Releases `latest` if unreachable), displays the optional SHA-256 checksum for verification, and prompts the officer to download and install.

---

## 6. Official 348 RSK CSV Rollout & Backup Procedure

### Full D1 Backup (`wrangler d1 export`)
Run before every rollout, schema migration, or bulk purge — and archive monthly off-platform:

```bash
cd web_portal
npx wrangler d1 export sss-rsk-fmis-db --remote --output "backup_$(date +%F).sql"
```

*(Windows PowerShell:)*
```powershell
cd web_portal
npx wrangler d1 export sss-rsk-fmis-db --remote --output "backup_$(Get-Date -Format yyyy-MM-dd).sql"
```

### Official 348 RSK Rollout Checklist
- [ ] **Take a pre-rollout D1 backup** (`wrangler d1 export` above) and store it safely offline.
- [ ] **Apply latest migrations:** `npx wrangler d1 migrations apply sss-rsk-fmis-db --remote`.
- [ ] **Prepare the official CSV** matching [`docs/rsk_master_template.csv`](rsk_master_template.csv):
  ```csv
  RSK code,RSK name,Mandal,Gram Panchayat,Village,Active (Y/N)
  ```
- [ ] **Verify source data:** exactly 348 active RSK codes, consistent Mandal spelling (case-sensitive for RBAC), and **zero PII** (no farmer names, phone numbers, or Aadhaar IDs).
- [ ] **Import via Web Portal:** **Admin & APK → Import CSV** (`POST /api/villages/import`, up to 1,000 rows per batch).
- [ ] **Purge synthetic sample records** after verifying backups and official rows:
  ```bash
  npx wrangler d1 execute sss-rsk-fmis-db --remote --command "DELETE FROM reports WHERE remarks LIKE 'Sample%';"
  npx wrangler d1 execute sss-rsk-fmis-db --remote --command "DELETE FROM villages WHERE rsk_name LIKE '%(Sample)%';"
  ```
- [ ] **Rotate pilot credentials:** replace demo passwords (`admin`, `mandal_ptp`, `field_ptp01`) with strong 12+ character unique passwords or enable Google Sign-In.
- [ ] **Disable pilot mode:** set `"PILOT_MODE": "false"` in `web_portal/wrangler.jsonc` and redeploy.
- [ ] **Configure signed release APKs** (Section 4) and register the signed release in **Admin & APK**.
- [ ] **Conduct a 10-RSK field pilot:** verify offline entry → two-way cloud sync → Mandal verification → 49-column Excel CSV reconciliation against physical registers before district-wide launch.

---

## 7. Quick Troubleshooting

| Symptom | Check / Fix |
| --- | --- |
| `release_apk.yml` warns about debug signing | Add the 4 `ANDROID_KEYSTORE_*` secrets **and** wire `key.properties` in `android/app/build.gradle.kts` (Section 4). |
| `deploy_web.yml` skips deploy step | Expected until `CLOUDFLARE_API_TOKEN` secret is added under GitHub Repo Secrets. |
| Google Sign-In button hidden or returns `501` | Run `npx wrangler secret put GOOGLE_CLIENT_ID` and confirm `/api/config` returns `"google_enabled": true`. |
| Google login works but officer sees 0 villages | Assign `mandal` / `rsk_code` in **Admin & APK → User Management**. |
| Android app rejects APK update ("App not installed") | Signing key changed (e.g., debug → release keystore). Uninstall old pilot build once, then install the signed release build. |

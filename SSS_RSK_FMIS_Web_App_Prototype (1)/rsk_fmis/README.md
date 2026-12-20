# Sri Sathya Sai District RSK Fodder Management (FMIS)

Working **pilot**, not production-authorized government software. No live government data is included.

## Run locally

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
export ADMIN_PASSWORD='replace-with-a-long-unique-password'
export SECRET_KEY='replace-with-a-long-random-secret'
python app.py
```

Open http://127.0.0.1:5000 and sign in as `admin` using the configured password. The application creates `fmis.sqlite3` locally. Admin adds official Mandal / RSK / GP / village mappings and field users. No official list of 348 RSKs has been imported.

## Pilot features

- Role-scoped field entry, mandal verification, district overview and CSV export.
- One report per village per reporting month; reports can be revised until verified.
- Livestock, dry/green fodder, individual/community/tank-bed cultivation, seed and trough fields.
- 30-day fodder gap = available stock minus 30-day need, separately for dry and green fodder.
- Seed balance and empty troughs calculated automatically; data validation for nonnegative values.
- Preliminary shortage flag when either fodder type available is below 50% of 30-day requirement.

## Required before production deployment

1. Obtain Health/Animal Husbandry/Agriculture district approvals, security and privacy review, hosting authorization.
2. Use HTTPS reverse proxy, managed PostgreSQL, backups, monitored logs, CSRF protection, rate limits, password reset/MFA, account lockout and secret management.
3. Introduce proper user administration, audit history, review/rejection workflow, server-side input limits, tests, accessibility and Telugu translations.
4. Upload verified official master list for 348 RSKs and all mapped villages; check for duplicate jurisdiction and village identifiers.
5. Set approved fodder norms by livestock category, and distinguish physical stock from forecast production.
6. Add separate seed-variety transaction table, weekly stock reporting, dry/green fodder expiry, historical comparisons and alerts.
7. Conduct a 10-RSK pilot and reconcile reports against field registers before district-wide rollout.

**Caution:** Do not expose the built-in development server or this prototype directly to the public internet. Use synthetic data during testing.

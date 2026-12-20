# Security Policy

## Pilot Scope Warning

This repository contains **pilot prototypes** for evaluation and workflow testing. It is **not** production-authorized government software:

- Local SQLite pilot auth uses salted iterative SHA-256 and pre-seeded demo credentials — replace with approved server-side authentication (Argon2id/scrypt, MFA, account lockout, session rotation) before public deployment.
- Release APKs published for pilot testing are signed with a **debug keystore**. Use a secured, offline release keystore for production distribution.
- Do **not** expose the Flask development server (`app.py`) directly to the public internet.

## Data Privacy

Baseline village reports intentionally exclude individual farmer names, Aadhaar numbers, and phone numbers. Do not add PII fields without official departmental privacy approval and encryption controls.

## Reporting a Vulnerability

Please report security issues privately through GitHub **Security Advisories** (or contact the repository maintainer directly) rather than opening a public issue containing exploit details.

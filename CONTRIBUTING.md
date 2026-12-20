# Contributing

Thank you for contributing to the Sri Sathya Sai District RSK Fodder Management (FMIS) pilot.

## Ground Rules

1. **No real government or personal data:** Never commit live village submissions, official staff contact info, farmer names, phone numbers, credentials, or production keystores. Use synthetic sample data only.
2. **Preserve domain invariants:**
   - Never combine Dry and Green fodder into one quantity.
   - Keep expected future production excluded from current physical stock.
   - District/Mandal deficits must sum local village deficits (do not net surpluses across villages).
   - Maintain one unique report per `(village_id, period)`.
3. **Verify before opening a PR:**
   - Flutter app (`rsk_fmis_android/`):
     ```bash
     dart analyze
     flutter test
     ```
   - Flask pilot (`SSS_RSK_FMIS_Web_App_Prototype (1)/rsk_fmis/`):
     ```bash
     python -m py_compile app.py
     ```
4. **Commit style:** Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
5. **Keep PRs focused:** One logical change per pull request, with updated tests and docs when formulas, CSV columns, or workflow rules change.

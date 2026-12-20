# Stock Dashboard Page

Static GitHub Pages site showing a list of stock tickers and their annualized returns over specified windows.

## Where things are
- `docs/requirements.md`: requirements v0.1 (FR-001 to FR-018, NFR-001 to NFR-006), data-source options, JSON data-file schema, open questions
- `docs/test-plan.md`: test cases TC-001 to TC-044, with a traceability matrix
- `docs/decisions-log.md`: ADR-001 to ADR-006, all Proposed and waiting for owner sign-off
- `docs/project-log.md`: running project log. Append an entry for every meaningful step.

## Working rules
- Keep all planning, decisions and progress logged in `docs/` (owner's request).
- Return math: CAGR = (end/start)^(1/years) - 1 on adjusted close. Windows under 1 year show cumulative return, not annualized. Insufficient history or bad prices show "—".
- No secrets in client-side code.

## Status (2026-12-19)
- Folder created and docs written. Git for Windows installed.
- **Public** GitHub repo: https://github.com/AdamDanklefsen/stock-dashboard-page (owner asked for public on 2026-12-19, replacing the earlier private choice).
- Next: owner answers the open questions and signs off the ADRs, then scaffold the site. GitHub Pages is not enabled yet.

## Open questions for the owner
- OQ-2 to OQ-3, OQ-5 to OQ-7: see docs/requirements.md. OQ-4 is answered: public repo.
- OQ-1: which tickers go on the starting list?

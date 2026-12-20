# Stock Dashboard Page

Static GitHub Pages site showing a list of stock tickers and their annualized returns over specified windows.

## Where things are
- `tickers.csv`: ticker list. `scripts/update-data.ps1`: pulls prices, writes `data/returns.json`. `scripts/returns.ps1`: return math. `tests/returns.tests.ps1`: tests. `index.html`, `style.css`, `app.js`: the page.
- `docs/requirements.md`: requirements v0.2 (FR-001 to FR-018, NFR-001 to NFR-006), data-source options, JSON data-file schema, open questions
- `docs/test-plan.md`: test cases TC-001 to TC-044, with a traceability matrix
- `docs/decisions-log.md`: ADR-001 to ADR-008, mostly Proposed and waiting for owner sign-off
- `docs/project-log.md`: running project log. Append an entry for every meaningful step.

## Working rules
- Keep all planning, decisions and progress logged in `docs/` (owner's request).
- Return math: every window is annualized, (end/start)^n - 1 on adjusted close, n = 52 (1W), 12 (1M), 4 (3M), 1 (1Y). The actual change shows beside it (ADR-007). Insufficient history or bad prices show "—".
- No secrets in client-side code.

## Status (2026-12-19)
- Folder created and docs written. Git for Windows installed.
- **Public** GitHub repo: https://github.com/AdamDanklefsen/stock-dashboard-page (owner asked for public on 2026-12-19, replacing the earlier private choice).
- Live site: https://adamdanklefsen.github.io/stock-dashboard-page/ (GitHub Pages, `main` branch root, owner approved 2026-12-19). Next: decide on scheduled refresh (OQ-3, OQ-5) and rewrite the test plan for the new windows.

## Open questions for the owner
- Owner wants prices to load fresh on each page refresh (2026-12-19). Yahoo blocks browser requests from other sites, so this needs a relay or another source: see OQ-3.
- OQ-3, OQ-5 to OQ-7: see docs/requirements.md. Answered: OQ-1 (tickers), OQ-2 (windows), OQ-4 (public repo).

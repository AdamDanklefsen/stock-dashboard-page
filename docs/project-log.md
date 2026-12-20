# Project Log: Stock Dashboard Page

Append new entries at the bottom, newest last. One entry per working session or milestone.

---

## 2026-12-19: Kickoff
**Done**
- Project folder created.
- PM wrote `docs/requirements.md` v0.1: 18 functional requirements (FR-001 to FR-018), 6 non-functional requirements (NFR-001 to NFR-006), data-file JSON schema.
- PM wrote `docs/test-plan.md` v0.1: 44 test cases (TC-001 to TC-044) with traceability matrix. Expected values in the return math checked with python.
- PM recorded proposed decisions ADR-001 to ADR-006 in `docs/decisions-log.md`, all **Proposed**.

**Open questions awaiting owner**
- OQ-1: Initial ticker list.
- OQ-2: Default return windows (proposed YTD, 6M, 1Y, 3Y, 5Y, 10Y).
- OQ-3: Data source approach (GitHub Actions + JSON recommended) and provider.
- OQ-4: Public vs private repo (Pages on a private repo needs a paid GitHub plan).
- OQ-5: Refresh frequency (proposed weekdays after US close).
- OQ-6: US-only or international tickers.
- OQ-7: Custom domain or default github.io URL.

**Next**
- Owner answers OQs and signs off ADRs.
- Then: scaffold repo, data job, calculation module plus unit tests (TC-001 to TC-019).

---
## 2026-12-19: Public GitHub repo
**Done**
- Initialized git (branch `main`) and published the project to https://github.com/AdamDanklefsen/stock-dashboard-page.

**Decisions**
- OQ-4 answered: the repo is public, at the owner's request. This replaces the earlier private choice.

**Next**
- Owner answers the remaining OQs and signs off ADRs. GitHub Pages is not enabled yet.

---
<!-- Template:
## YYYY-MM-DD: Title
**Done**
-
**Decisions** (link ADR-NNN)
-
**Open / blocked**
-
**Next**
-
-->

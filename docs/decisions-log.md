# Decision Log

Lightweight ADRs. Newest at the bottom. Status: Proposed → Accepted / Rejected / Superseded.

---

## ADR-001: Static site on GitHub Pages
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off)
- **Decision:** Build a static HTML/CSS/JS site served by GitHub Pages. No backend, no framework needed.
- **Rationale:** Free hosting, no server to maintain, enough for a single-user read-only watchlist.

## ADR-002: Data via scheduled GitHub Actions job writing a JSON file
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off; see OQ-3)
- **Decision:** A scheduled workflow fetches end-of-day adjusted prices, computes returns and commits `data/returns.json`. The page only reads that file.
- **Rationale:** Keeps the API key in GitHub Actions secrets (client-side keys can't be hidden). API calls don't grow with page views, so rate limits are not a problem. The page still works with the last good data if the provider is down. The alternative, client-side fetch of a CORS-enabled API, was rejected as the default for these reasons.

## ADR-003: CAGR for windows of 1 year or more, using nominal window length
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off)
- **Decision:** `CAGR = (P_end / P_start)^(1/N) − 1`, where N is the window's nominal length in years. Start date = nearest prior trading day to (as-of minus N years); Feb 29 is clamped to month-end.
- **Rationale:** This is the standard, comparable figure that most finance sites use. Nominal N keeps the numbers easy to check and stable when the start moves a day or two because of weekends or holidays.

## ADR-004: Windows under 1 year shown as cumulative, not annualized
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off)
- **Decision:** For YTD and `nM` with n < 12, show `P_end / P_start − 1` and label the column as cumulative.
- **Rationale:** Annualizing short periods magnifies noise and misleads (e.g. +10% in 6 months would show as +21%).

## ADR-005: Use adjusted close prices
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off)
- **Decision:** All returns use split- and dividend-adjusted close (total-return basis). The page says so in a footnote.
- **Rationale:** Raw close shows fake drops at splits and leaves out dividends, which understates long-run returns.

## ADR-006: Show "—" instead of partial-period numbers
- **Date:** 2026-12-19
- **Status:** Proposed (pending owner sign-off)
- **Decision:** If there is no valid price on or before the window start, or a price is invalid (missing, ≤ 0), show "—".
- **Rationale:** A number computed over a shorter period than the column header says is wrong and misleading.

---
<!-- Template for new entries:
## ADR-NNN: Title
- **Date:** YYYY-MM-DD
- **Status:** Proposed | Accepted | Rejected | Superseded by ADR-NNN
- **Decision:**
- **Rationale:**
-->

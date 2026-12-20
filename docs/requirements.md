# Stock Dashboard Page: Requirements v0.1

**Status:** Draft, awaiting owner sign-off | **Date:** 2026-12-19 | **Author:** PM

## 1. Overview
A static GitHub Pages website that shows a table of stock tickers with their returns over configurable time windows (e.g. YTD, 6M, 1Y, 3Y, 5Y, 10Y).

## 2. Goals
- Show one table of the owner's watchlist with returns per window, easy to read on desktop and phone.
- Run with no server, no paid services and no secrets in the browser.
- Let the owner change tickers and windows by editing one config file.

## 3. Non-goals
- Real-time or intraday quotes.
- Portfolio tracking (positions, cost basis, P&L, taxes).
- User accounts, multi-user support, alerts or notifications.
- Charts (could come in a later version).
- Investment advice or recommendations.

## 4. Target user
A single individual investor viewing their own watchlist. They are also the maintainer, comfortable editing a config file in the repo.

## 5. Constraints and data-source approach
GitHub Pages serves static files only. No server-side code can run on a request.

| | (a) Client-side fetch of a CORS-enabled API | (b) Scheduled GitHub Actions job writes a JSON data file (**recommended**) |
|---|---|---|
| Secrets | API key is visible in client JS to anyone | Key stored as a GitHub Actions secret, never shipped to the browser |
| Rate limits | Every page view uses API quota; N tickers x M views | One fetch per schedule run, independent of traffic |
| Reliability | Page breaks when the API is down, slow or changes CORS policy | Page always shows the last good data, with a timestamp |
| Freshness | Live on each load | As fresh as the schedule (e.g. once a day after US market close) |
| Complexity | Simpler: no CI | Needs a workflow plus a fetch script; history visible in git |

**Recommendation:** (b), as the default. End-of-day data is enough for multi-year returns. **Open decision for the owner** (see OQ-3).

## 6. Functional requirements

| ID | Requirement | Priority | Acceptance criteria |
|---|---|---|---|
| FR-001 | **Configurable ticker list.** Tickers come from a config file in the repo (e.g. `config/tickers.json`). | Must | Adding or removing a ticker in the config and re-running the data job adds or removes its row, with no code change. Duplicate tickers are reported and shown only once. Tickers are case-insensitive and shown uppercase. |
| FR-002 | **Configurable return windows.** Windows come from the same config (e.g. `["YTD","6M","1Y","3Y","5Y","10Y"]`). Supported units: `nM` (months), `nY` (years), `YTD`. | Must | Changing the config changes the table columns, in config order. An invalid window string fails the data job with a clear error, and the last good data file stays in place. |
| FR-003 | **Annualized return (CAGR)** for windows of 1 year or more: `CAGR = (P_end / P_start)^(1/years) − 1`, where `years` is the window's nominal length N in years (e.g. 5 for 5Y). | Must | Matches the unit-test values in the test plan to 2 decimal places. |
| FR-004 | **Windows under 1 year are cumulative, not annualized**: `return = P_end / P_start − 1`. This applies to `nM` with n < 12 and to `YTD`. Such columns are labelled clearly (e.g. a "cumulative" note in the header or legend). | Must | A 6M window with prices 100 then 110 shows 10.00%, not an annualized figure. The legend states which columns are cumulative. |
| FR-005 | **Adjusted close.** All calculations use split- and dividend-adjusted close prices (total-return basis). The page says so in a footnote. | Must | The data file records `priceBasis: "adjusted_close"`. A footnote reads roughly "Returns use adjusted close (splits and dividends)". A ticker with a known split shows no artificial drop. |
| FR-006 | **Window date resolution.** End date = latest trading day in the data (the "as-of" date). Target start = as-of date minus N calendar months/years. If that calendar date does not exist (e.g. Feb 29 in a non-leap year), use the last day of that month. If the target start is not a trading day (weekend or holiday), use the **nearest prior trading day**. YTD start = last trading day of the previous calendar year. | Must | Matches the date test cases (weekend, holiday, leap day, month-end). |
| FR-007 | **Insufficient history.** If the ticker has no price on or before the target start date, show "—" (em dash), never a number computed from a shorter period. | Must | A ticker that listed 2 years ago shows "—" for 3Y/5Y/10Y. A tooltip or `aria-label` says "Insufficient history". |
| FR-008 | **Invalid prices.** A start or end price that is missing, zero, negative or non-numeric gives "—" for that cell, and the issue is logged in the data job output. | Must | See TC-008 to TC-011. No `NaN`, `Infinity` or `-100%` artifacts appear. |
| FR-009 | **Sortable table.** Clicking a column header (ticker or any return column) sorts by it; clicking again reverses the order. "—" values always sort last, in either direction. | Must | Ticker sorts A–Z then Z–A. A return column sorts high to low then low to high. The active column and direction are shown visually and via `aria-sort`. |
| FR-010 | **Last-updated timestamp.** The page shows the data's as-of trading date and the time the data file was generated. | Must | Both values come from the data file, not the browser clock. Shown near the table. |
| FR-011 | **Stale-data warning.** If `generatedAt` is more than 4 calendar days old, show a visible warning. | Should | Fixture with an old `generatedAt` shows the warning; fresh data does not. |
| FR-012 | **Error states.** If the data file fails to load or fails schema validation, show a clear error message instead of an empty or broken table. A failure for one ticker does not hide the others. | Must | Missing or invalid file shows "Data unavailable" with no JS exception. A ticker flagged with an error shows "—" in its cells and an error note on its row. |
| FR-013 | **Responsive layout.** Usable at 360 px width without horizontal page scroll. The table may scroll horizontally inside its container, with the ticker column fixed. | Must | At 360 px, 768 px and 1280 px all data is reachable and text is not clipped. |
| FR-014 | **Accessibility basics.** Semantic `<table>` with `<th scope>`, sort controls are `<button>` elements inside headers, visible focus indicator, colour is never the only signal (negative values also carry a "−" sign). | Must | Axe scan has no serious or critical violations. Sorting works with keyboard alone. |
| FR-015 | **Positive/negative styling.** Positive returns in a green tone, negative in red, both meeting AA contrast, with the sign always shown. | Should | Visual check plus contrast check (NFR-002). |
| FR-016 | **Number formatting.** Percentages to 2 decimal places with a `%` suffix and an explicit sign (e.g. `+14.87%`, `−29.29%`, `0.00%`). | Must | Formatter unit tests pass (TC-018). |
| FR-017 | **Ticker display name.** Optional company name next to the ticker, from config or data. | Could | If a name is provided it shows; if not, the ticker alone shows. |
| FR-018 | **Disclaimer.** Footer says the data is for information only and is not investment advice, and names the data source. | Should | Footer text is present. |

## 7. Non-functional requirements

| ID | Requirement | Acceptance criteria |
|---|---|---|
| NFR-001 | **Performance.** First render under 2 s on a mid-range phone over 4G. Data file under 200 KB for up to 50 tickers. No framework required. | Lighthouse performance ≥ 90 on mobile. Measured data file size within budget. |
| NFR-002 | **Accessibility.** WCAG 2.1 AA: text contrast ≥ 4.5:1, full keyboard operation including sort, screen-reader-announced sort state. | Axe has no serious or critical issues. Manual keyboard and screen-reader check passes. Lighthouse accessibility ≥ 95. |
| NFR-003 | **Browser support.** Latest 2 versions of Chrome, Edge, Firefox and Safari (desktop), plus iOS Safari and Android Chrome. | Manual smoke test on each passes. |
| NFR-004 | **No secrets in client code.** No API keys or tokens in any file served by Pages or committed to the repo. | Secret scan of the repo and the built site finds nothing. Keys live only in GitHub Actions secrets. |
| NFR-005 | **Maintainability.** Return calculation is a pure, unit-tested module separate from the UI. Tickers and windows change by config only. A README covers setup, config and running the job. | Calculation module has ≥ 90% line coverage. A config change needs no code edit. |
| NFR-006 | **Data job reliability.** A failed fetch never overwrites the last good data file. The job fails visibly in GitHub Actions. | Simulated API failure leaves the existing file unchanged and the workflow run red. |

## 8. Data model: `data/returns.json`

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "StockDashboardData",
  "type": "object",
  "required": ["schemaVersion", "generatedAt", "asOf", "priceBasis", "source", "windows", "tickers"],
  "properties": {
    "schemaVersion": { "const": 1 },
    "generatedAt": { "type": "string", "format": "date-time", "description": "UTC time the job wrote the file" },
    "asOf": { "type": "string", "format": "date", "description": "Latest trading day used as window end" },
    "priceBasis": { "const": "adjusted_close" },
    "source": { "type": "string", "description": "Data provider name" },
    "windows": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["id", "label", "annualized"],
        "properties": {
          "id": { "type": "string", "pattern": "^(YTD|[0-9]+[MY])$" },
          "label": { "type": "string" },
          "annualized": { "type": "boolean", "description": "true if window >= 1 year (CAGR), false if cumulative" }
        }
      }
    },
    "tickers": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["symbol", "returns"],
        "properties": {
          "symbol": { "type": "string" },
          "name": { "type": ["string", "null"] },
          "lastClose": { "type": ["number", "null"] },
          "error": { "type": ["string", "null"], "description": "Set if fetch failed for this ticker" },
          "returns": {
            "type": "object",
            "description": "Keyed by window id",
            "additionalProperties": {
              "type": "object",
              "required": ["value", "status"],
              "properties": {
                "value": { "type": ["number", "null"], "description": "Decimal fraction, e.g. 0.148698; null if not computable" },
                "status": { "enum": ["ok", "insufficient_history", "invalid_price", "error"] },
                "startDate": { "type": ["string", "null"], "format": "date" },
                "startPrice": { "type": ["number", "null"] },
                "endPrice": { "type": ["number", "null"] }
              }
            }
          }
        }
      }
    }
  }
}
```

The UI shows "—" whenever `value` is `null` or `status` is not `"ok"`.

## 9. Open questions for the owner
- **OQ-1:** Which tickers should be on the initial watchlist?
- **OQ-2:** Which return windows should be shown by default? (Proposed: YTD, 6M, 1Y, 3Y, 5Y, 10Y.)
- **OQ-3:** Data source: approve the scheduled GitHub Actions + JSON file approach (recommended), or prefer client-side API fetch? And which provider (free tier, needs adjusted close and 10+ years of history)?
- **OQ-4:** Public or private repo? GitHub Pages on a private repo requires a paid GitHub plan (Pro, Team or Enterprise). On a free plan the repo, and therefore the watchlist, must be public.
- **OQ-5:** How often should data refresh? (Proposed: once per weekday after US market close.)
- **OQ-6:** US-listed tickers only, or international/other currencies too? (Affects the trading calendar and FX handling.)
- **OQ-7:** Custom domain, or the default `<user>.github.io/<repo>` URL?

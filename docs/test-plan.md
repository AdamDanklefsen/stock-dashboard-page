# Stock Dashboard Page: Test Plan v0.1

**Status:** Draft | **Date:** 2026-12-19 | **Traces to:** requirements.md v0.1

> **v1 note (2026-12-19):** the owner chose the windows 1D, 1W, 1M, 3M and 1Y, all annualized (ADR-007). Cases below that use YTD, 6M or multi-year windows, or that expect short windows to stay cumulative (TC-001 to TC-004, TC-006, TC-007, TC-012, TC-015b to TC-017, TC-019, TC-021, TC-023, TC-027, TC-029), do not match v1 as written and need rewriting. `tests/returns.tests.ps1` covers the v1 return math, start dates, price parsing and ticker cleanup.

## Conventions
- **Types:** unit (pure functions: return math, date resolution, formatting), integration (data job + config + data file), e2e (browser against a fixture data file), manual.
- Expected return values are decimal fractions, shown here as % rounded to 2 dp. Every number was checked with `python3`. Unit tests should assert within ±0.00005 of the exact value.
- **Trading calendar fixture (unit tests):** NYSE calendar. Closed on weekends, 2025-12-25 (Christmas) and 2026-04-03 (Good Friday).
- "—" means the value is `null`, the status is not `ok`, and the cell displays an em dash.

## A. Return math (unit)

| ID | Req | Preconditions / input | Steps | Expected result |
|---|---|---|---|---|
| TC-001 | FR-003 | Window 5Y, P_start = 100, P_end = 200 | Call `computeReturn(100, 200, "5Y")` | 2^(1/5) − 1 = **0.148698 → +14.87%**, status `ok` |
| TC-002 | FR-003 | Window 3Y, P_start = 50, P_end = 75 | Compute | 1.5^(1/3) − 1 = **0.144714 → +14.47%** |
| TC-003 | FR-003 | Window 10Y, P_start = 100, P_end = 300 | Compute | 3^(1/10) − 1 = **0.116123 → +11.61%** |
| TC-004 | FR-003 | (a) 2Y, 100 → 50. (b) 3Y, 80 → 60 | Compute both | (a) 0.5^(1/2) − 1 = **−0.292893 → −29.29%**. (b) 0.75^(1/3) − 1 = **−0.091440 → −9.14%** |
| TC-005 | FR-003 | Window 1Y, 100 → 112 | Compute | **+12.00%** (CAGR over exactly 1 year equals cumulative). `annualized = true` |
| TC-006 | FR-003 | Window 5Y, 100 → 100 | Compute | **0.00%**, status `ok` (not "—") |
| TC-007 | FR-004 | (a) 6M, 100 → 110. (b) YTD, 100 → 105. (c) YTD, 100 → 95 | Compute | (a) **+10.00%** cumulative, not annualized (annualizing would give 21.00%; must NOT appear). (b) **+5.00%**. (c) **−5.00%**. All `annualized = false` |
| TC-008 | FR-008 | 5Y, P_start = 0, P_end = 200 | Compute | `null`, status `invalid_price`, displays "—". No exception, no `Infinity` |
| TC-009 | FR-008 | 5Y, P_start = −10, P_end = 200; and P_start = 100, P_end = −5 | Compute both | Both `null`, status `invalid_price`. No `NaN` |
| TC-010 | FR-008 | 3Y, P_start = `null` (and separately `undefined`, `"abc"`), P_end = 120 | Compute each | All `null`, status `invalid_price` |
| TC-011 | FR-008 | 5Y, P_start = 100, P_end = 0 | Compute | `null`, status `invalid_price`. Must NOT show −100.00% |

## B. Window date resolution (unit)

| ID | Req | Preconditions / input | Steps | Expected result |
|---|---|---|---|---|
| TC-012 | FR-006, FR-007 | As-of 2026-12-18 (Fri). Window 5Y means target 2021-12-18 (Sat), which resolves to prior trading day 2021-12-17 (Fri). (a) Series starts 2021-12-17. (b) Series starts 2021-12-20 (Mon) | Resolve start and compute for each | (a) startDate = 2021-12-17, status `ok` (exactly enough history). (b) No price on or before the target, so `null`, status `insufficient_history`, "—". Must NOT fall forward to 2021-12-20 |
| TC-013 | FR-006 | As-of 2026-12-14 (Mon), window 1Y | Resolve start | Target 2025-12-14 (Sun) resolves to **2025-12-12 (Fri)** |
| TC-014 | FR-006 | (a) Target 2025-12-25 (Thu, Christmas). (b) Target 2026-04-03 (Fri, Good Friday) | Resolve start for each | (a) **2025-12-24 (Wed)**. (b) **2026-04-02 (Thu)** |
| TC-015 | FR-006 | As-of 2024-02-29 (Thu, leap day). (a) Window 1Y. (b) Window 4Y | Resolve start for each | (a) 2023-02-29 does not exist, so clamp to **2023-02-28 (Tue)**, a trading day. (b) Target 2020-02-29 (Sat) resolves to **2020-02-28 (Fri)** |
| TC-016 | FR-006 | As-of 2026-08-31 (Mon), window 6M | Resolve start | 2026-02-31 does not exist, so clamp to 2026-02-28 (Sat), which resolves to **2026-02-27 (Fri)** |
| TC-017 | FR-006, FR-004 | As-of 2026-12-18, window YTD | Resolve start | **2025-12-31 (Wed)**, the last trading day of the previous year |

## C. Formatting and config parsing (unit)

| ID | Req | Preconditions / input | Steps | Expected result |
|---|---|---|---|---|
| TC-018 | FR-016 | Values 0.1486983, −0.2928932, 0, 0.1, `null` | Call `formatPct(v)` | `+14.87%`, `−29.29%`, `0.00%`, `+10.00%`, `—` |
| TC-019 | FR-002 | Window strings `"6M"`, `"12M"`, `"1Y"`, `"10Y"`, `"YTD"`; invalid `"0Y"`, `"1W"`, `"abc"`, `""` | Call `parseWindow(s)` | Valid strings parse. `annualized`: 6M false, 12M true, 1Y true, 10Y true, YTD false. Invalid strings throw a descriptive error |

## D. Data job (integration)

| ID | Req | Preconditions | Steps | Expected result |
|---|---|---|---|---|
| TC-020 | FR-001 | Mocked price API. Config `["aapl","MSFT","MSFT"]` | Run job | Output has AAPL and MSFT once each (uppercase). Duplicate reported in the log |
| TC-021 | FR-001, FR-002 | Existing good data file | Add ticker `VTI` and window `"3Y"` to config, run job | New row and new column present. No code changed |
| TC-022 | FR-005 | Fixture: 2:1 split mid-window. Raw close 200 → 100. Adjusted close 100 → 100 | Run job, window 1Y | Return **0.00%** (from adjusted close), not −50.00%. File has `priceBasis: "adjusted_close"` |
| TC-023 | FR-002, NFR-006 | Existing good data file. Config contains `"1W"` | Run job | Job exits non-zero with a clear message. Existing data file byte-identical |
| TC-024 | NFR-006 | Existing good data file. API mock returns 500 / timeout | Run job (workflow) | Data file unchanged and not committed. Workflow run marked failed |
| TC-025 | FR-012, NFR-005 | Generated data file | Validate against the JSON schema (requirements §8) in CI | Validates. A deliberately broken fixture fails validation |

## E. UI (e2e unless noted)

| ID | Req | Preconditions | Steps | Expected result |
|---|---|---|---|---|
| TC-026 | FR-009 | Fixture with tickers MSFT, AAPL, VTI | Click Ticker header; click again | AAPL, MSFT, VTI; then VTI, MSFT, AAPL. `aria-sort` = ascending, then descending |
| TC-027 | FR-009 | Fixture 5Y values: A +10%, B "—", C −5%, D +20% | Click 5Y header; click again | D, A, C, B; then C, A, D, B ("—" last both times) |
| TC-028 | FR-009, FR-014, NFR-002 | Page loaded | Tab to a header sort button, press Enter, then Space | Focus visible. Sort toggles on each key. Screen reader announces sort state |
| TC-029 | FR-004 | Fixture with 6M, YTD, 1Y columns | Inspect headers and legend | 6M and YTD marked cumulative; 1Y+ marked annualized |
| TC-030 | FR-005, FR-018 | Page loaded | Inspect footer | Adjusted-close footnote, data source name and not-investment-advice disclaimer present |
| TC-031 | FR-010 | Fixture `asOf` 2026-12-18, `generatedAt` 2026-12-18T22:15:00Z; browser clock set to a different date | Load page | Shows as-of 2026-12-18 and generated time from the file, not the browser clock |
| TC-032 | FR-011 | (a) `generatedAt` 5 days before browser date. (b) 1 day before | Load page | (a) Stale warning visible. (b) No warning |
| TC-033 | FR-012 | Data file returns 404 | Load page | "Data unavailable" message. No uncaught JS error in console |
| TC-034 | FR-012 | Data file is malformed JSON / fails schema | Load page | Same error state as TC-033 |
| TC-035 | FR-012, FR-007 | Fixture: one ticker with `error` set; one with `insufficient_history` for 10Y | Load page | Error ticker row shows "—" plus an error note; other rows normal. Insufficient cell shows "—" with label "Insufficient history" |
| TC-036 | FR-013 | Page loaded | View at 360, 768 and 1280 px widths | No page-level horizontal scroll. Table scrolls within its container, ticker column fixed. No clipped text |
| TC-037 | FR-014, NFR-002 | Page loaded | Run axe-core | Zero serious/critical violations. `<th scope>` present. Negative values carry "−" sign |
| TC-038 | FR-015, NFR-002 | (manual) Final colour palette | Measure contrast of positive/negative text on background | Each ≥ 4.5:1 |
| TC-039 | FR-017 | Fixture: one ticker with `name`, one without | Load page | Name shown when present; ticker alone otherwise |

## F. Non-functional (manual / CI)

| ID | Req | Type | Steps | Expected result |
|---|---|---|---|---|
| TC-040 | NFR-001 | manual / CI | Lighthouse mobile run on deployed page. Measure data file size with 50-ticker fixture | Performance ≥ 90. First render < 2 s. File < 200 KB |
| TC-041 | NFR-003 | manual | Smoke test (load, sort, resize) on latest 2 Chrome, Edge, Firefox, Safari; iOS Safari; Android Chrome | All pass |
| TC-042 | NFR-004 | CI | Run a secret scanner (e.g. gitleaks) on repo and built site; grep served files for key patterns | No findings |
| TC-043 | NFR-005 | CI | Coverage report for calculation module; review that TC-021 needed no code change | ≥ 90% line coverage |
| TC-044 | NFR-002 | manual | Lighthouse accessibility; screen-reader pass (NVDA or VoiceOver) over table and sort | Score ≥ 95; headers, values and sort state read correctly |

## Traceability matrix

| Req | Priority | Test cases |
|---|---|---|
| FR-001 | Must | TC-020, TC-021 |
| FR-002 | Must | TC-019, TC-021, TC-023 |
| FR-003 | Must | TC-001, TC-002, TC-003, TC-004, TC-005, TC-006 |
| FR-004 | Must | TC-007, TC-017, TC-029 |
| FR-005 | Must | TC-022, TC-030 |
| FR-006 | Must | TC-012, TC-013, TC-014, TC-015, TC-016, TC-017 |
| FR-007 | Must | TC-012, TC-035 |
| FR-008 | Must | TC-008, TC-009, TC-010, TC-011 |
| FR-009 | Must | TC-026, TC-027, TC-028 |
| FR-010 | Must | TC-031 |
| FR-011 | Should | TC-032 |
| FR-012 | Must | TC-025, TC-033, TC-034, TC-035 |
| FR-013 | Must | TC-036 |
| FR-014 | Must | TC-028, TC-037 |
| FR-015 | Should | TC-038 |
| FR-016 | Must | TC-018 |
| FR-017 | Could | TC-039 |
| FR-018 | Should | TC-030 |
| NFR-001 | — | TC-040 |
| NFR-002 | — | TC-028, TC-037, TC-038, TC-044 |
| NFR-003 | — | TC-041 |
| NFR-004 | — | TC-042 |
| NFR-005 | — | TC-025, TC-043 |
| NFR-006 | — | TC-023, TC-024 |

Every FR and NFR has at least one test case.

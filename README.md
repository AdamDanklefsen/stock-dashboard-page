# Stock Dashboard Page

GitHub Pages website displaying a list of stock tickers and their annualized returns over the last day, week, month, three months and year.

- **Change the tickers:** edit `tickers.csv`, one ticker per line under the `ticker` header.
- **Refresh the prices:** `powershell -ExecutionPolicy Bypass -File scripts/update-data.ps1`. This writes `data/returns.json`, which the page reads.
- **Run the tests:** `powershell -ExecutionPolicy Bypass -File tests/returns.tests.ps1`

Live site: https://adamdanklefsen.github.io/stock-dashboard-page/

Prices come from Yahoo Finance's unofficial chart endpoint. For information only, not investment advice.

# Run: powershell -ExecutionPolicy Bypass -File tests/returns.tests.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'scripts/returns.ps1')
$script:failed = 0; $script:count = 0
function Check($Name, $Actual, $Expected) {
    $script:count++
    $same = if ($Expected -is [double]) { ($null -ne $Actual) -and [math]::Abs($Actual - $Expected) -lt 0.00005 } else { $Actual -eq $Expected }
    if (-not $same) { $script:failed++; Write-Host "FAIL $Name`: expected '$Expected', got '$Actual'" }
}
function Rows([string[]]$Dates) { foreach ($d in $Dates) { [pscustomobject]@{ date = $d; adjClose = 100.0 } } }

# Annualizing: expected values worked out independently of the code
Check '1Y 100 to 112' (Get-Return 100 112 1).annualized 0.12
Check '3M 100 to 110 = 1.1^4' (Get-Return 100 110 4).annualized 0.4641
Check '1M 100 to 101 = 1.01^12' (Get-Return 100 101 12).annualized 0.126825
Check '1W 100 to 101 = 1.01^52' (Get-Return 100 101 52).annualized 0.677689
Check '1D 100 to 100.1 = 1.001^252' (Get-Return 100 100.1 252).annualized 0.286435
Check '3M 100 to 90 = 0.9^4' (Get-Return 100 90 4).annualized (-0.3439)
Check 'actual return kept' (Get-Return 100 110 4).actual 0.1
Check 'flat' (Get-Return 100 100 252).annualized 0.0
foreach ($bad in 0, -10, $null, 'abc', [double]::NaN) {
    Check "bad start '$bad'" (Get-Return $bad 200 1).status 'invalid_price'
    Check "bad end '$bad'" (Get-Return 100 $bad 1).annualized $null
}

# Start dates
Check '1D over a weekend' (Get-StartRow (Rows '2026-12-10','2026-12-11','2026-12-14') '1D').date '2026-12-11'
Check '1W' (Get-StartRow (Rows '2026-12-10','2026-12-11','2026-12-14','2026-12-18') '1W').date '2026-12-11'
Check '1W start on a holiday uses the prior day' (Get-StartRow (Rows '2025-12-24','2025-12-26','2026-01-01') '1W').date '2025-12-24'
Check '1Y start on a Sunday' (Get-StartRow (Rows '2025-12-12','2025-12-15','2026-12-14') '1Y').date '2025-12-12'
Check '1Y from leap day' (Get-StartRow (Rows '2023-02-28','2023-03-01','2024-02-29') '1Y').date '2023-02-28'
Check '3M month-end clamp' (Get-StartRow (Rows '2026-02-27','2026-03-02','2026-05-31') '3M').date '2026-02-27'
Check '1M month-end clamp' (Get-StartRow (Rows '2026-02-27','2026-03-02','2026-03-31') '1M').date '2026-02-27'
Check 'never starts later than the window' (Get-StartRow (Rows '2025-12-22','2026-12-18') '1Y') $null
Check 'short history status' (Get-TickerReturns (Rows '2026-12-17','2026-12-18'))['1Y'].status 'insufficient_history'
Check 'one day of history' (Get-TickerReturns (Rows '2026-12-18'))['1D'].status 'insufficient_history'

# Yahoo parsing: split-adjusted prices, gaps skipped, unfinished session dropped
$chart = @'
{"meta":{"gmtoffset":-18000,"currentTradingPeriod":{"regular":{"start":1797604200,"end":1797627600}}},
 "timestamp":[1797431400,1797517800,1797604200],
 "indicators":{"quote":[{"close":[200,null,100]}],"adjclose":[{"adjclose":[100,null,100]}]}}
'@ | ConvertFrom-Json
$after = @(ConvertFrom-YahooChart $chart 1797630000)
Check 'gap skipped' $after.Count 2
Check 'exchange date' $after[-1].date '2026-12-18'
Check 'split does not show as a loss' (Get-TickerReturns $after)['1D'].actual 0.0
Check 'open session dropped' @(ConvertFrom-YahooChart $chart 1797610000).Count 1

# tickers.csv
$tmp = [IO.Path]::GetTempFileName()
Set-Content $tmp "ticker`nCAT`nNVDa`n ctas `n`ncat"
Check 'ticker cleanup' ((Get-TickerList $tmp 3>$null) -join ',') 'CAT,NVDA,CTAS'
Remove-Item $tmp

Write-Host "$($script:count - $script:failed) of $($script:count) checks passed"
if ($script:failed) { exit 1 }

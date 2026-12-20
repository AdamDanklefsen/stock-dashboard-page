# Pure functions for the return math. No network or file writes here.

# PeriodsPerYear is the annualizing exponent: annualized = (end / start) ^ PeriodsPerYear - 1
$ReturnWindows = @(
    [pscustomobject]@{ id = '1D'; label = '1 day';    periodsPerYear = 252 }   # trading days in a year
    [pscustomobject]@{ id = '1W'; label = '1 week';   periodsPerYear = 52 }
    [pscustomobject]@{ id = '1M'; label = '1 month';  periodsPerYear = 12 }
    [pscustomobject]@{ id = '3M'; label = '3 months'; periodsPerYear = 4 }
    [pscustomobject]@{ id = '1Y'; label = '1 year';   periodsPerYear = 1 }
)

# Reads the ticker column: trimmed, uppercase, blanks and duplicates dropped.
function Get-TickerList([string]$Path) {
    $seen = @{}
    foreach ($row in (Import-Csv -Path $Path)) {
        $t = "$($row.ticker)".Trim().ToUpperInvariant()
        if (-not $t) { continue }
        if ($t -notmatch '^[A-Z0-9.^=-]+$') { throw "Invalid ticker '$t' in $Path" }
        if ($seen[$t]) { Write-Warning "Duplicate ticker $t ignored"; continue }
        $seen[$t] = $true
        $t
    }
}

# $Prices: objects with date ('yyyy-MM-dd') and adjClose, oldest first; the last one is the window end.
# Returns the start row, or $null when there is not enough history.
function Get-StartRow($Prices, [string]$WindowId) {
    $Prices = @($Prices)
    if ($WindowId -eq '1D') {
        if ($Prices.Count -lt 2) { return $null }
        return $Prices[$Prices.Count - 2]
    }
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $end = [datetime]::ParseExact($Prices[-1].date, 'yyyy-MM-dd', $inv)
    $target = switch ($WindowId) {
        '1W' { $end.AddDays(-7) }
        '1M' { $end.AddMonths(-1) }   # AddMonths clamps to the end of a shorter month
        '3M' { $end.AddMonths(-3) }
        '1Y' { $end.AddYears(-1) }
        default { throw "Unknown window '$WindowId'" }
    }
    $key = $target.ToString('yyyy-MM-dd', $inv)
    for ($i = $Prices.Count - 1; $i -ge 0; $i--) {
        if ([string]::CompareOrdinal($Prices[$i].date, $key) -le 0) { return $Prices[$i] }
    }
    return $null
}

function Test-Price($p) {
    ($p -is [ValueType]) -and ($p -isnot [bool]) -and ([double]$p -gt 0) -and -not [double]::IsInfinity([double]$p)
}

function Get-Return($Start, $End, [double]$PeriodsPerYear) {
    if (-not (Test-Price $Start) -or -not (Test-Price $End)) {
        return [pscustomobject]@{ annualized = $null; actual = $null; status = 'invalid_price' }
    }
    $ratio = [double]$End / [double]$Start
    $annual = [math]::Pow($ratio, $PeriodsPerYear) - 1
    if ([double]::IsInfinity($annual)) {
        return [pscustomobject]@{ annualized = $null; actual = $ratio - 1; status = 'invalid_price' }
    }
    [pscustomobject]@{ annualized = $annual; actual = $ratio - 1; status = 'ok' }
}

function Get-TickerReturns($Prices) {
    $Prices = @($Prices)
    $out = [ordered]@{}
    foreach ($w in $ReturnWindows) {
        $s = Get-StartRow $Prices $w.id
        if ($null -eq $s) {
            $out[$w.id] = [ordered]@{ annualized = $null; actual = $null; status = 'insufficient_history'; startDate = $null; startPrice = $null; endPrice = $null }
            continue
        }
        $r = Get-Return $s.adjClose $Prices[-1].adjClose $w.periodsPerYear
        $out[$w.id] = [ordered]@{
            annualized = $r.annualized; actual = $r.actual; status = $r.status
            startDate = $s.date; startPrice = $s.adjClose; endPrice = $Prices[-1].adjClose
        }
    }
    $out
}

# Turns a Yahoo chart result into price rows. Days without a price are skipped,
# and so is today's bar while the market is still open.
function ConvertFrom-YahooChart($Result, [long]$NowUnix) {
    $stamps = @($Result.timestamp)
    $adj = @($Result.indicators.adjclose[0].adjclose)
    $close = @($Result.indicators.quote[0].close)
    $session = $Result.meta.currentTradingPeriod.regular
    for ($i = 0; $i -lt $stamps.Count; $i++) {
        if ($null -eq $adj[$i]) { continue }
        if ($stamps[$i] -ge $session.start -and $NowUnix -lt $session.end) { continue }
        $local = [DateTimeOffset]::FromUnixTimeSeconds([long]$stamps[$i] + [long]$Result.meta.gmtoffset)
        [pscustomobject]@{
            date = $local.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
            adjClose = [double]$adj[$i]; close = [double]$close[$i]
        }
    }
}

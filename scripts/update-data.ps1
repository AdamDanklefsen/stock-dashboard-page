# Pulls daily prices for every ticker in tickers.csv and writes data/returns.json.
# If nothing can be fetched, it fails and leaves the existing file alone.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'returns.ps1')
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$tickers = @(Get-TickerList (Join-Path $root 'tickers.csv'))
if (-not $tickers.Count) { throw 'tickers.csv has no tickers' }

$fetched = foreach ($t in $tickers) {
    try {
        $url = "https://query1.finance.yahoo.com/v8/finance/chart/$([uri]::EscapeDataString($t))?range=2y&interval=1d"
        $chart = (Invoke-RestMethod -Uri $url -UserAgent 'Mozilla/5.0' -TimeoutSec 30).chart.result[0]
        $prices = @(ConvertFrom-YahooChart $chart ([DateTimeOffset]::UtcNow.ToUnixTimeSeconds()))
        if (-not $prices.Count) { throw 'no prices returned' }
        Write-Host "$t`: $($prices.Count) days, $($prices[0].date) to $($prices[-1].date)"
        [pscustomobject]@{ symbol = $t; name = $chart.meta.longName; prices = $prices; error = $null }
    } catch {
        Write-Warning "$t failed: $($_.Exception.Message)"
        [pscustomobject]@{ symbol = $t; name = $null; prices = @(); error = 'Price data could not be fetched' }
    }
    Start-Sleep -Milliseconds 300
}

$good = @($fetched | Where-Object { -not $_.error })
if (-not $good.Count) { throw 'No ticker could be fetched. data/returns.json was not changed.' }
$asOf = @($good | ForEach-Object { $_.prices[-1].date } | Sort-Object)[-1]   # @() keeps this a list when only one ticker succeeded

$rows = foreach ($f in $fetched) {
    if (-not $f.error -and $f.prices[-1].date -ne $asOf) { $f.error = "Latest price is from $($f.prices[-1].date)" }
    $ok = -not $f.error
    [ordered]@{
        symbol = $f.symbol; name = $f.name; error = $f.error
        lastClose = $(if ($ok) { [math]::Round($f.prices[-1].close, 2) } else { $null })
        returns = $(if ($ok) { Get-TickerReturns $f.prices } else { @{} })
    }
}

$data = [ordered]@{
    schemaVersion = 1
    generatedAt = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
    asOf = $asOf
    priceBasis = 'adjusted_close'
    source = 'Yahoo Finance'
    windows = $ReturnWindows
    tickers = @($rows)
}
$dir = Join-Path $root 'data'
if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
$json = $data | ConvertTo-Json -Depth 8
[IO.File]::WriteAllText((Join-Path $dir 'returns.json'), $json + "`n", (New-Object Text.UTF8Encoding $false))
Write-Host "Wrote data/returns.json, as of $asOf"

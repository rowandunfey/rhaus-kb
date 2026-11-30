# Live status for the read-only duplicate scan of E:. Ctrl-C to close.
$p = 'C:\Users\rowan\AppData\Local\Temp\claude\c112d75f0cf40f23\1e5b5b2d-4895-4eb7-ad55-40a90444b2fb\scratchpad\hashE\progress.txt'
while ($true) {
    Clear-Host
    Write-Host "DUPLICATE SCAN OF E:  (read-only; refreshes every 5 s)" -ForegroundColor Cyan
    Write-Host ""
    $t = Get-Content $p -Raw -ErrorAction SilentlyContinue
    if ($t) { Write-Host ("  " + $t.Trim()) } else { Write-Host "  starting..." }
    if ($t -match '([\d.,]+) / ([\d.,]+) GB') {
        $a = [double]($Matches[1] -replace ',', ''); $b = [double]($Matches[2] -replace ',', '')
        $pct = [math]::Min([double]1, $a / [math]::Max([double]0.001, $b)); $f = [int](50 * $pct)
        Write-Host ("  [" + ('#' * $f) + ('.' * (50 - $f)) + "]  {0:P1}" -f $pct)
    }
    Start-Sleep 5
}

# Live status for the copy to D:\Archive. Ctrl-C to close.
$p = 'C:\Users\rowan\AppData\Local\Temp\claude\c112d75f0cf40f23\1e5b5b2d-4895-4eb7-ad55-40a90444b2fb\scratchpad\D_progress.txt'
$log = Join-Path $PSScriptRoot 'data\D_copy_log.tsv'
while ($true) {
    Clear-Host
    Write-Host "COPY TO D:\Archive  (sources read-only; every file checksum-verified; refreshes every 5 s)" -ForegroundColor Cyan
    Write-Host ""
    $t = Get-Content $p -Raw -ErrorAction SilentlyContinue
    if ($t) { Write-Host ("  " + $t.Trim()) } else { Write-Host "  starting..." }
    if ($t -match '([\d.,]+) / ([\d.,]+) GB') {
        $a = [double]($Matches[1] -replace ',', ''); $b = [double]($Matches[2] -replace ',', '')
        $pct = [math]::Min([double]1, $a / [math]::Max([double]0.001, $b)); $f = [int](50 * $pct)
        Write-Host ("  [" + ('#' * $f) + ('.' * (50 - $f)) + "]  {0:P1}" -f $pct)
    }
    if (Test-Path $log) {
        $fails = @(Select-String -Path $log -Pattern '^FAIL' -ErrorAction SilentlyContinue)
        Write-Host ""; Write-Host ("  Failures: {0}" -f $fails.Count) -ForegroundColor $(if ($fails.Count) { 'Red' } else { 'Green' })
        $fails | Select-Object -Last 5 | ForEach-Object { "    " + (($_.Line -split "`t")[1, 3] -join '  ->  ') }
        Write-Host ""; Write-Host "  Last copied:" -ForegroundColor Yellow
        Get-Content $log -Tail 3 | ForEach-Object { "    D:\Archive\" + ($_ -split "`t")[4] }
    }
    Start-Sleep 5
}

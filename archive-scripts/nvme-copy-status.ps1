# Live status for the NVMe-image copy. Read-only; Ctrl-C to stop.
$s = 'C:\Users\rowan\AppData\Local\Temp\claude\c112d75f0cf40f23\1e5b5b2d-4895-4eb7-ad55-40a90444b2fb\scratchpad'
$totalFiles = 13421; $totalGB = 140.4
while ($true) {
    Clear-Host
    Write-Host "NVMe IMAGE -> E:\Archive\_Staging\From NVMe image   (refreshes every 3 s, Ctrl-C to close)" -ForegroundColor Cyan
    Write-Host ""
    $p = Get-Content "$s\NV_progress.txt" -Raw -ErrorAction SilentlyContinue
    if ($p) {
        Write-Host ("  " + $p.Trim())
        $gb = 0.0; if ($p -match '([\d.,]+) GB copied') { $gb = [double]($Matches[1] -replace ',', '') }
        $pct = [math]::Min([double]1, [double]($gb / $totalGB)); $w = 50; $f = [int]($w * $pct)
        Write-Host ("  [" + ('#' * $f) + ('.' * ($w - $f)) + "]  {0:P1} of {1:N1} GB" -f $pct, $totalGB)
    } else { Write-Host "  starting..." }
    if (Test-Path "$s\NV_log.tsv") {
        $fails = @(Select-String -Path "$s\NV_log.tsv" -Pattern '^FAIL' -ErrorAction SilentlyContinue)
        Write-Host ""
        Write-Host ("  Failures: {0}" -f $fails.Count) -ForegroundColor $(if ($fails.Count) { 'Red' } else { 'Green' })
        $fails | Select-Object -Last 5 | ForEach-Object { "    " + (($_.Line -split "`t")[1, 3] -join '  ->  ') }
        Write-Host ""
        Write-Host "  Last copied:" -ForegroundColor Yellow
        Get-Content "$s\NV_log.tsv" -Tail 3 | ForEach-Object { "    " + ($_ -split "`t")[1] }
    }
    Start-Sleep 3
}

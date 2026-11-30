# Live status for the second copy (D:\Archive -> T7 Shield). Ctrl-C to close; closing this does not stop the copy.
$p = Join-Path $PSScriptRoot 'data\second_copy_progress.txt'; $log = Join-Path $PSScriptRoot 'data\second_copy_log.tsv'
while ($true) {
    Clear-Host
    Write-Host "SECOND COPY: D:\Archive -> G:\Archive (T7 Shield). D: is only read; every file checksum-verified." -ForegroundColor Cyan; Write-Host ""
    $t = Get-Content $p -Raw -ErrorAction SilentlyContinue
    if ($t) { Write-Host ("  " + $t.Trim()) } else { Write-Host "  starting (listing files)..." }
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
        Get-Content $log -Tail 3 | ForEach-Object { "    G:\Archive\" + ($_ -split "`t")[1] }
    }
    Start-Sleep 5
}

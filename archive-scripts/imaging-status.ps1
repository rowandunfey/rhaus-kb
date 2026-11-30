# Live status for the F: file rescue. Read-only; Ctrl-C to stop.
$rq = 'C:\Users\rowan\AppData\Local\Temp\claude\c112d75f0cf40f23\1e5b5b2d-4895-4eb7-ad55-40a90444b2fb\scratchpad\rq'
$total = 4702; $totalGB = 118.4
$seen = @{}; $okFiles = 0; $dmgFiles = 0; $okGB = 0.0; $badMB = 0.0; $other = 0
$prioNames = @{ '1' = 'Photos (RAW/TIF/PSD/JPG)'; '2' = 'Video'; '3' = '3D / SketchUp'; '4' = 'Photogrammetry & exports'; '5' = 'Documents'; '6' = 'Other'; '9' = 'Deferred (Milan/Nachtwey/JN names)' }
$t0 = Get-Date
while ($true) {
    foreach ($f in Get-ChildItem $rq -Filter '*.result.json' -ErrorAction SilentlyContinue) {
        if ($seen.ContainsKey($f.Name)) { continue }
        try { $r = Get-Content $f.FullName -Raw | ConvertFrom-Json } catch { continue }
        $seen[$f.Name] = 1
        if ($f.Name -notmatch '^\d_\d{5}') { continue }
        if ($r.status -ne 'done') { $other++; continue }
        $okGB += $r.okBytes / 1GB
        if (@($r.bad).Count -gt 0) { $dmgFiles++; $badMB += (@($r.bad) | Measure-Object -Property len -Sum).Sum / 1MB } else { $okFiles++ }
    }
    $pending = @(Get-ChildItem $rq -Filter '*.req.json' -ErrorAction SilentlyContinue)
    $cur = Get-ChildItem $rq -Filter '*.progress' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $done = $okFiles + $dmgFiles + $other
    Clear-Host
    Write-Host "F: FILE RESCUE - live status   (refreshes every 3 s, Ctrl-C to close)" -ForegroundColor Cyan
    Write-Host ""
    $pct = if ($total) { $done / $total } else { 0 }
    $w = 50; $fill = [int]($w * $pct)
    Write-Host ("Files: {0:N0} / {1:N0}  ({2:P1})" -f $done, $total, $pct)
    Write-Host ("[" + ('#' * $fill) + ('.' * ($w - $fill)) + "]")
    Write-Host ("Data:  {0:N1} / {1:N1} GB read OK" -f $okGB, $totalGB)
    Write-Host ""
    Write-Host ("  Complete, no errors : {0:N0}" -f $okFiles) -ForegroundColor Green
    Write-Host ("  Recovered w/ gaps   : {0:N0}   ({1:N1} MB unreadable so far, to retry later)" -f $dmgFiles, $badMB) -ForegroundColor $(if ($dmgFiles) { 'Yellow' } else { 'Green' })
    if ($other) { Write-Host ("  Failed / other      : {0:N0}" -f $other) -ForegroundColor Red }
    Write-Host ""
    if ($pending.Count) {
        $nextPri = ($pending | Sort-Object Name | Select-Object -First 1).Name.Substring(0, 1)
        Write-Host ("Now working on: priority {0} - {1}" -f $nextPri, $prioNames[$nextPri]) -ForegroundColor Yellow
    }
    if ($cur) {
        $req = $cur.Name -replace '\.progress$', ''
        Write-Host ("Current file progress: " + (Get-Content $cur.FullName -ErrorAction SilentlyContinue))
    }
    $el = (Get-Date) - $t0
    if ($el.TotalMinutes -gt 2 -and $okGB -gt 0) { Write-Host ("Elapsed (this window): {0:hh\:mm\:ss}" -f $el) }
    if (-not (Test-Path "$rq\READY")) { Write-Host ""; Write-Host "Helper is not running (finished, stopped, or drive disconnected)." -ForegroundColor Red }
    Start-Sleep 3
}

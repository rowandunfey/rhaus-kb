# Detaches the WD from WSL and sets it back online in Windows, so this PC doesn't remember it as offline.
$o = Join-Path $PSScriptRoot 'data\detach_wd.txt'
$env:WSL_UTF8 = 1
$r = wsl.exe --unmount \\.\PHYSICALDRIVE2 2>&1 | Out-String
"unmount exit=$LASTEXITCODE $r" | Out-File $o
$d = Get-Disk | Where-Object { $_.SerialNumber -and $_.SerialNumber.Trim() -eq 'WX51D38KU61U' }
if ($d) { Set-Disk -Number $d.Number -IsOffline $false; Get-Disk -Number $d.Number | Select-Object Number, FriendlyName, IsOffline, OperationalStatus | Out-String | Add-Content $o }
else { "WD not found by serial" | Add-Content $o }

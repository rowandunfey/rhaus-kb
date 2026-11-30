# AKIRA (Mac HFS+ system SSD, 500 GB, in the Sabrent adapter): read-only keeper scan against the archive catalog.
# Reads E: only (via MacDrive). Writes data\ssd-akira-500\scan.csv: every file under E:\Users with Action and, for keepers, Status:
#   archived (checksum already in catalog) | new (checksum not in catalog). Only files whose size occurs in the catalog are hashed
#   for the duplicate check; every other keeper is hashed too, so the copy step can verify against it.
$ErrorActionPreference = 'Stop'
if ((Get-Volume -DriveLetter E).FileSystemLabel -ne 'AKIRA') { throw 'E: is not AKIRA.' }
$o = "$PSScriptRoot\data\ssd-akira-500"; $U = 'E:\Users\rowandunfey\'
$byHash = @{}; foreach ($f in Import-Csv 'D:\Archive\_Catalog\files.csv') { $byHash[$f.SHA256] = $f.ArchivePath }
$rows = foreach ($l in Get-Content "$o\listing-users.txt") { if ($l -match '^\s+(\d+)\s+(\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2})\s+(E:\\.+)$') { [pscustomobject]@{Size=[int64]$matches[1]; Modified=$matches[2]; Path=$matches[3]} } }
$junkExt = '.lrdata','.lrv','.thm','.skb','.tmp','.ds_store','.localized','.app','.iso','.dmg','.pkg','.tgz','.exe','.msi','.plist','.log','.db-journal','.lock'
$i = 0; $t0 = Get-Date
$out = foreach ($r in $rows) {
  $i++; $p = $r.Path; $rel = if ($p.StartsWith($U)) { $p.Substring($U.Length) } else { $p.Substring(9) }; $ext = [IO.Path]::GetExtension($p).ToLower()
  $act = 'keep'; $why = ''
  switch -Regex ($rel) {
    '^Library\\Mail\\'                     { $why = 'mail'; break }
    '^Library\\'                           { $act='leave'; $why='app data / caches'; break }
    '^Shared\\'                            { $act='leave'; $why='shared app content (Maschine library etc.)'; break }
    '^\.'                                  { $act='leave'; $why='app cache'; break }
    '\.lrdata\\'                           { $act='leave'; $why='Lightroom previews'; break }
    'Refugees'                             { $act='leave'; $why='excluded (your request: Refugees edit)'; break }
    'Milan'                                { $act='leave'; $why='excluded (your request: Milan)'; break }
    '^Downloads\\(Maschine|Microsoft Windows)' { $act='leave'; $why='installer / software'; break }
    '^Movies\\Akira'                       { $act='leave'; $why='commercial movie'; break }
    '~\.skp$'                              { $act='leave'; $why='SketchUp autosave'; break }
    '(^|\\)\.(DS_Store|localized)$|\\\._'  { $act='leave'; $why='Mac metadata'; break }
  }
  if ($act -eq 'keep' -and ($junkExt -contains $ext -or $r.Size -eq 0)) { $act='leave'; $why='installer / system / cache / empty' }
  $h = ''; $st = ''; $match = ''
  if ($act -eq 'keep') {
    try { $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } catch { $st = 'unreadable'; $match = $_.Exception.Message }
    if ($h) { if ($byHash.ContainsKey($h)) { $st = 'archived'; $match = $byHash[$h] } else { $st = 'new'; $byHash[$h] = "(this drive) $rel" } }
    if ($i % 200 -eq 0) { Write-Progress -Activity 'AKIRA scan' -Status "$i of $($rows.Count)" -PercentComplete (100*$i/$rows.Count) }
  }
  [pscustomobject]@{Action=$act; Reason=$why; Status=$st; Rel=$rel; Source=$p; Bytes=$r.Size; Modified=$r.Modified; SHA256=$h; Match=$match}
}
$out | Export-Csv "$o\scan.csv" -NoTypeInformation -Encoding UTF8
$out | Group Action, Reason, Status | % { '{0,-60} {1,7} files {2,8:N2} GB' -f $_.Name, $_.Count, (($_.Group | Measure Bytes -Sum).Sum / 1GB) }
'elapsed: ' + ((Get-Date) - $t0)

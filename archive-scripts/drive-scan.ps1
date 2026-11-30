#Requires -Version 7
# Generic read-only keeper scan of a source drive against the archive catalog (D:\Archive\_Catalog\files.csv).
# Lists the whole drive with robocopy /L, classifies each file keep/leave, then SHA-256s every keeper whose size occurs in the
# catalog (a keeper with a size the catalog doesn't have is new without needing a hash). Writes <Out>\scan.csv. Reads the drive only.
param(
  [Parameter(Mandatory)][string]$Drive,          # e.g. E:
  [Parameter(Mandatory)][string]$Label,          # expected volume label (safety check)
  [Parameter(Mandatory)][string]$Out,            # data folder
  [string[]]$LeaveTop = @(),                     # top-level folders to leave out entirely: 'name=reason'
  [switch]$SkipListing
)
$ErrorActionPreference = 'Stop'
$dl = $Drive.TrimEnd(':', '\')
if ((Get-Volume -DriveLetter $dl).FileSystemLabel -ne $Label) { throw "$Drive is not '$Label'." }
New-Item -ItemType Directory -Force $Out | Out-Null
$root = "${dl}:\"
if (-not $SkipListing) { robocopy $root "$Out\_nonexistent_dest" /E /L /BYTES /NJH /NC /NDL /FP /TS /XJ /R:0 /W:0 /UNILOG:"$Out\listing.txt" | Out-Null }
$sizes = [Collections.Generic.HashSet[long]]::new(); $byHash = @{}
foreach ($f in Import-Csv 'D:\Archive\_Catalog\files.csv') { [void]$sizes.Add([long]$f.Bytes); $byHash[$f.SHA256] = $f.ArchivePath }
$top = @{}; foreach ($x in $LeaveTop) { $n, $r = $x.Split('=', 2); $top[$n.ToLower()] = $r }
$sysTop = 'applications','system','library','private','usr','bin','sbin','cores','dev','etc','tmp','var','volumes','home','net','network','incompatible software','system volume information','$recycle.bin'
$junkExt = '.lrdata','.lrv','.thm','.skb','.tmp','.app','.iso','.dmg','.pkg','.tgz','.exe','.msi','.dll','.plist','.log','.lock','.idlk','.ds_store','.localized','.apdisk'
$rows = foreach ($l in [IO.File]::ReadLines("$Out\listing.txt")) { if ($l -match '^\s+(\d+)\s+(\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2})\s+(.+)$') { [pscustomobject]@{Size=[int64]$matches[1]; Modified=$matches[2]; Path=$matches[3]} } }
$i = 0; $t0 = Get-Date
$res = foreach ($r in $rows) {
  $i++; $rel = $r.Path.Substring($root.Length); $first = ($rel -split '\\')[0].ToLower(); $ext = [IO.Path]::GetExtension($rel).ToLower()
  $act = 'keep'; $why = ''
  if ($rel -notmatch '\\') { $first = '' }
  if ($first -and $top.ContainsKey($first)) { $act = 'leave'; $why = $top[$first] }
  elseif ($first -and $sysTop -contains $first) { $act = 'leave'; $why = 'system / applications' }
  elseif ($rel -match '(^|\\)\.(fseventsd|Spotlight-V100|Trashes|vol|TemporaryItems|DocumentRevisions-V100|PKInstallSandboxManager)(\\|$)') { $act = 'leave'; $why = 'Mac system metadata' }
  elseif ($rel -match '\\Library\\(?!Mail\\)' ) { $act = 'leave'; $why = 'app data / caches' }
  elseif ($rel -match '\\(Applications|SteamLibrary)\\|\.app\\|\.lrdata\\|\.photoslibrary\\(resources|private|Thumbnails|Previews)\\') { $act = 'leave'; $why = 'applications / previews' }
  elseif ($rel -match 'Refugees|REFUGEES') { $act = 'leave'; $why = 'excluded (your request: Refugees edit)' }
  elseif ($rel -match 'Milan') { $act = 'leave'; $why = 'excluded (your request: Milan)' }
  elseif ($rel -match '~\.skp$|(^|\\)\._|(^|\\)\.DS_Store$') { $act = 'leave'; $why = 'autosave / Mac metadata' }
  elseif ($junkExt -contains $ext -or $r.Size -eq 0) { $act = 'leave'; $why = 'installer / system / cache / empty' }
  $h = ''; $st = ''; $m = ''
  if ($act -eq 'keep') {
    if ($sizes.Contains($r.Size)) {
      try { $h = (Get-FileHash -LiteralPath $r.Path -Algorithm SHA256).Hash } catch { $st = 'unreadable'; $m = $_.Exception.Message }
      if ($h) { if ($byHash.ContainsKey($h)) { $st = 'archived'; $m = $byHash[$h] } else { $st = 'new'; $byHash[$h] = "(this drive) $rel" } }
    } else { $st = 'new' }
    if ($i % 500 -eq 0) { [IO.File]::WriteAllText("$Out\progress.txt", "$i of $($rows.Count) files, $(((Get-Date)-$t0).ToString('hh\:mm\:ss'))") }
  }
  [pscustomobject]@{Action=$act; Reason=$why; Status=$st; Rel=$rel; Source=$r.Path; Bytes=$r.Size; Modified=$r.Modified; SHA256=$h; Match=$m}
}
$res | Export-Csv "$Out\scan.csv" -NoTypeInformation -Encoding UTF8
[IO.File]::WriteAllText("$Out\progress.txt", "DONE $($rows.Count) files, $(((Get-Date)-$t0).ToString('hh\:mm\:ss'))")
$res | Group Action, Reason, Status | % { '{0,-60} {1,8} files {2,8:N2} GB' -f $_.Name, $_.Count, (($_.Group | Measure Bytes -Sum).Sum / 1GB) }

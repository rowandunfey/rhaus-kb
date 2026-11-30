#Requires -Version 7
# Import AKIRA's new keepers into D:\Archive. E: is only read. Uses data\ssd-akira-500\scan.csv (checksums already taken).
# Destination: a new file goes into the archive folder that already holds its archived siblings from the same source folder;
# failing that, under Other\AKIRA Mac (2014-2017)\<path under the user folder>. Same name, different content -> " (alt N)".
# Each copy is re-read and must match the scan checksum; dates are kept; catalog files are appended (backups first). Resumable.
param([switch]$DryRun)
$ErrorActionPreference = 'Stop'
if ((Get-Volume -DriveLetter E).FileSystemLabel -ne 'AKIRA') { throw 'E: is not AKIRA.' }
$o = "$PSScriptRoot\data\ssd-akira-500"; $Arch = 'D:\Archive'; $cat = "$Arch\_Catalog"; $drive = 'AKIRA Mac SSD 500GB (Sabrent adapter)'
$other = 'Other\AKIRA Mac (2014-2017)'
$s = Import-Csv "$o\scan.csv"
# map source folder -> archive folder, from archived siblings
# prefix map: strip the common trailing path of each archived (source, archive) pair -> (source prefix -> archive prefix), majority vote
$votes = @{}
foreach ($r in ($s | ? { $_.Status -eq 'archived' -and $_.Match -notlike '(this drive)*' -and $_.Match -notlike 'Other\VR PC SATA SSD*' -and $_.Rel -like 'Pictures\*' })) {
  $sa = $r.Rel -split '\\'; $sb = $r.Match -split '\\'; $i = $sa.Count - 1; $j = $sb.Count - 1
  while ($i -gt 1 -and $j -gt 0 -and $sa[$i] -eq $sb[$j]) { $i--; $j-- }   # never strip the project folder itself (a[1])
  if ($i -lt 1) { continue }   # need at least Pictures\<project>
  for ($k = 1; $k -le 1; $k++) {   # project level only: Pictures\<project> -> archive project folder; the rest of the path is kept as is   # source prefix a[0..k] votes for the archive prefix at the same depth from the matched tail
    $jj = $j - ($i - $k); if ($jj -lt 0) { continue }
    $sp = $sa[0..$k] -join '\'; $ap = $sb[0..$jj] -join '\'
    if (-not $votes[$sp]) { $votes[$sp] = @{} }; $votes[$sp][$ap] = 1 + [int]$votes[$sp][$ap]
  }
}
$pre = @{}; foreach ($k in $votes.Keys) {
  $v = ($votes[$k].GetEnumerator() | Sort Value -Desc | Select -First 1).Key
  $par = Split-Path $v -Parent; $pre[$k] = $v
  if ($par) { $same = "$par\$(Split-Path $k -Leaf)"; if (Test-Path -LiteralPath "$Arch\$same") { $pre[$k] = $same } }   # exact-name archive folder wins
}
function MapRel($rel) {
  $sa = $rel -split '\\'
  for ($k = $sa.Count - 2; $k -ge 1; $k--) { $sp = $sa[0..$k] -join '\'; if ($pre.ContainsKey($sp)) { return (Join-Path $pre[$sp] (($sa[($k + 1)..($sa.Count - 1)]) -join '\')) } }
  return $null
}
$paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($f in Import-Csv "$cat\files.csv") { [void]$paths.Add($f.ArchivePath) }
if (-not $DryRun) { $st = Get-Date -Format 'yyyyMMdd-HHmm'; Copy-Item "$cat\files.csv" "$cat\files_before_akira_$st.csv"; Copy-Item "$cat\known-copies.csv" "$cat\known-copies_before_akira_$st.csv" }
$log = "$o\import_log.tsv"; $done = [Collections.Generic.HashSet[string]]::new()
if (Test-Path $log) { foreach ($l in Get-Content $log) { [void]$done.Add($l.Split("`t")[1]) } }
function Q($v) { '"' + ("$v" -replace '"', '""') + '"' }
$fo = $null; $ko = $null
if (-not $DryRun) { $fo = [IO.StreamWriter]::new("$cat\files.csv", $true, [Text.UTF8Encoding]::new($false)); $ko = [IO.StreamWriter]::new("$cat\known-copies.csv", $true, [Text.UTF8Encoding]::new($false)) }
$buf = New-Object byte[] 4MB; $new = 0; $newB = [int64]0; $fail = 0; $plan = @()
try {
  foreach ($r in $s) {
    if ($done.Contains($r.Source)) { continue }
    if ($r.Status -ne 'new') {
      if (-not $DryRun) {
        $status = if ($r.Action -eq 'leave') { "left out ($($r.Reason))" } else { 'duplicate of archived file' }
        $ap = if ($r.Status -eq 'archived') { $r.Match } else { '' }
        $ko.WriteLine((@($drive, $r.Source, $r.Bytes, $r.Modified, $r.SHA256, $status, $ap) | % { Q $_ }) -join ','); Add-Content $log "SKIP`t$($r.Source)"
      }
      continue
    }
    $m = MapRel $r.Rel
    $base = if ($m) { $m } else { Join-Path $other $r.Rel }
    $ap = $base; $n = 2
    while ($paths.Contains($ap) -or [IO.File]::Exists("$Arch\$ap")) { $ap = Join-Path (Split-Path $base -Parent) ([IO.Path]::GetFileNameWithoutExtension($base) + " (alt $n)" + [IO.Path]::GetExtension($base)); $n++ }
    [void]$paths.Add($ap); $new++; $newB += [int64]$r.Bytes
    if ($DryRun) { $plan += [pscustomobject]@{ArchivePath=$ap; Bytes=[int64]$r.Bytes; Source=$r.Source}; continue }
    try {
      $fi = [IO.FileInfo]::new($r.Source); $d = "$Arch\$ap"; $tmp = "$d.PARTIAL"
      [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d)); if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
      $in = [IO.FileStream]::new($r.Source, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan); $out = [IO.FileStream]::new($tmp, 'CreateNew', 'Write', 'None', 4MB)
      try { while (($k = $in.Read($buf, 0, $buf.Length)) -gt 0) { $out.Write($buf, 0, $k) } } finally { $in.Close(); $out.Close() }
      $h2 = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash
      if ($h2 -ne $r.SHA256) { [IO.File]::Delete($tmp); throw 'verify mismatch' }
      [IO.File]::Move($tmp, $d); [IO.File]::SetCreationTimeUtc($d, $fi.CreationTimeUtc); [IO.File]::SetLastWriteTimeUtc($d, $fi.LastWriteTimeUtc)
      $fo.WriteLine((@($ap, $fi.Length, $h2, $r.Source, $fi.LastWriteTime.ToString('s')) | % { Q $_ }) -join ','); $fo.Flush()
      $ko.WriteLine((@($drive, $r.Source, $fi.Length, $fi.LastWriteTime.ToString('s'), $h2, 'copied', $ap) | % { Q $_ }) -join ','); $ko.Flush()
      Add-Content $log "OK`t$($r.Source)`t$h2`t$ap"
    } catch { $fail++; Add-Content $log "FAIL`t$($r.Source)`t$($_.Exception.Message)" }
  }
} finally { if ($fo) { $fo.Close() }; if ($ko) { $ko.Close() } }
if ($DryRun) { $plan | Export-Csv "$o\plan.csv" -NoTypeInformation -Encoding UTF8 }
'{0}new: {1} files, {2:N2} GB. failures: {3}' -f ($(if ($DryRun) { '[dry run] ' } else { '' })), $new, ($newB / 1GB), $fail

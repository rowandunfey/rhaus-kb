#Requires -Version 7
# Generic import of a scanned drive's new keepers into D:\Archive (reads the source only). Input: <Out>\scan.csv from drive-scan.ps1.
#  - Rows matching -Leave patterns are recorded as left out; rows matching -Hold are skipped for now (re-run later without them).
#  - Destination: if >= 60% of the archived files in the same source folder sit in one archive folder, the new file goes there;
#    otherwise under <Other>\<path on the drive>. Same name, different content -> " (alt N)".
#  - Each file is hashed while being read, the copy is re-read and must match; dates kept; catalog appended (backups first). Resumable.
param(
  [Parameter(Mandatory)][string]$Drive, [Parameter(Mandatory)][string]$Label, [Parameter(Mandatory)][string]$Out,
  [Parameter(Mandatory)][string]$DriveName, [Parameter(Mandatory)][string]$Other,
  [string[]]$Leave = @(),   # 'regex=reason'
  [string[]]$Hold = @(),    # regex
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$dl = $Drive.TrimEnd(':', '\'); if ((Get-Volume -DriveLetter $dl).FileSystemLabel -ne $Label) { throw "$Drive is not '$Label'." }
$Arch = 'D:\Archive'; $cat = "$Arch\_Catalog"
$s = Import-Csv "$Out\scan.csv"
$lv = foreach ($x in $Leave) { $p, $r = $x.Split('=', 2); [pscustomobject]@{P = $p; R = $r } }
$dirMap = @{}
foreach ($g in ($s | ? { $_.Status -eq 'archived' -and $_.Match -notlike '(this drive)*' } | Group { Split-Path $_.Source -Parent })) {
  $c = $g.Group | Group { Split-Path $_.Match -Parent } | Sort Count -Desc | Select -First 1
  if ($c.Count -ge [math]::Ceiling($g.Count * 0.6)) { $dirMap[$g.Name] = $c.Name }
}
$paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$known = @{}; foreach ($f in Import-Csv "$cat\files.csv") { [void]$paths.Add($f.ArchivePath); $known[$f.SHA256] = $f.ArchivePath }
if (-not $DryRun) { $st = Get-Date -Format 'yyyyMMdd-HHmm'; Copy-Item "$cat\files.csv" "$cat\files_before_import_$st.csv"; Copy-Item "$cat\known-copies.csv" "$cat\known-copies_before_import_$st.csv" }
$log = "$Out\import_log.tsv"; $done = [Collections.Generic.HashSet[string]]::new()
if (Test-Path $log) { foreach ($l in [IO.File]::ReadLines($log)) { $c = $l.Split("`t"); if ($c[0] -ne 'FAIL') { [void]$done.Add($c[1]) } } }
function Remove-Retry($p) { for ($z = 0; $z -lt 20; $z++) { try { if ([IO.File]::Exists($p)) { [IO.File]::Delete($p) }; return } catch { Start-Sleep -Milliseconds 500 } }; Add-Content "$Out\undeleted_staging.txt" $p }
function Q($v) { '"' + ("$v" -replace '"', '""') + '"' }
$fo = $null; $ko = $null; $lg = $null
if (-not $DryRun) {
  $enc = [Text.UTF8Encoding]::new($false)
  $fo = [IO.StreamWriter]::new("$cat\files.csv", $true, $enc); $ko = [IO.StreamWriter]::new("$cat\known-copies.csv", $true, $enc); $lg = [IO.StreamWriter]::new($log, $true, $enc)
}
$buf = New-Object byte[] 4MB; $new = 0; $newB = [int64]0; $dup = 0; $fail = 0; $held = 0; $heldB = [int64]0; $plan = [Collections.Generic.List[object]]::new(); $i = 0; $t0 = Get-Date
try {
  foreach ($r in $s) {
    $i++
    if ($done.Contains($r.Source)) { continue }
    $why = $null
    if ($r.Action -eq 'leave') { $why = $r.Reason } else { foreach ($x in $lv) { if ($r.Rel -match $x.P) { $why = $x.R; break } } }
    if (-not $why -and $r.Status -ne 'new' -and $r.Status -ne 'archived') { $why = "unreadable: $($r.Match)" }
    if ($why) { if (-not $DryRun) { $ko.WriteLine((@($DriveName, $r.Source, $r.Bytes, $r.Modified, $r.SHA256, "left out ($why)", '') | % { Q $_ }) -join ','); $lg.WriteLine("LEFT`t$($r.Source)") }; continue }
    $isHeld = $false; foreach ($h in $Hold) { if ($r.Rel -match $h) { $isHeld = $true; break } }
    if ($isHeld) { $held++; $heldB += [int64]$r.Bytes; continue }
    if ($r.Status -eq 'archived' -and $r.Match -notlike '(this drive)*') {
      $dup++; if (-not $DryRun) { $ko.WriteLine((@($DriveName, $r.Source, $r.Bytes, $r.Modified, $r.SHA256, 'duplicate of archived file', $r.Match) | % { Q $_ }) -join ','); $lg.WriteLine("DUP`t$($r.Source)") }; continue
    }
    $dir = Split-Path $r.Source -Parent; $name = Split-Path $r.Source -Leaf
    $base = if ($dirMap.ContainsKey($dir)) { "$($dirMap[$dir])\$name" } else { "$Other\$($r.Rel)" }
    if ($DryRun) {
      $ap = $base; $n = 2; while ($paths.Contains($ap)) { $ap = "$(Split-Path $base -Parent)\$([IO.Path]::GetFileNameWithoutExtension($base)) (alt $n)$([IO.Path]::GetExtension($base))"; $n++ }
      [void]$paths.Add($ap); $new++; $newB += [int64]$r.Bytes; $plan.Add([pscustomobject]@{ArchivePath = $ap; Bytes = $r.Bytes; Source = $r.Source }); continue
    }
    try {
      $fi = [IO.FileInfo]::new($r.Source)
      $in = [IO.FileStream]::new($r.Source, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan)
      $hs = [Security.Cryptography.IncrementalHash]::CreateHash('SHA256')
      $ms = $null; $tmpSrc = $null
      # hash while copying to a temp file in the archive's staging folder, then decide (duplicate content = discard)
      $stage = "$Arch\_Catalog\_staging"; [void][IO.Directory]::CreateDirectory($stage); $tmpSrc = "$stage\$([guid]::NewGuid()).part"
      $wr = [IO.FileStream]::new($tmpSrc, 'CreateNew', 'Write', 'None', 4MB)
      try { while (($k = $in.Read($buf, 0, $buf.Length)) -gt 0) { $hs.AppendData($buf, 0, $k); $wr.Write($buf, 0, $k) } } finally { $in.Close(); $wr.Close() }
      $h1 = [Convert]::ToHexString($hs.GetHashAndReset())
      if ($known.ContainsKey($h1)) {
        Remove-Retry $tmpSrc; $dup++
        $ko.WriteLine((@($DriveName, $r.Source, $fi.Length, $fi.LastWriteTime.ToString('s'), $h1, 'duplicate of archived file', $known[$h1]) | % { Q $_ }) -join ','); $lg.WriteLine("DUP`t$($r.Source)"); continue
      }
      $h2 = (Get-FileHash -LiteralPath $tmpSrc -Algorithm SHA256).Hash
      if ($h2 -ne $h1) { Remove-Retry $tmpSrc; throw 'verify mismatch' }
      $ap = $base; $n = 2; while ($paths.Contains($ap) -or [IO.File]::Exists("$Arch\$ap")) { $ap = "$(Split-Path $base -Parent)\$([IO.Path]::GetFileNameWithoutExtension($base)) (alt $n)$([IO.Path]::GetExtension($base))"; $n++ }
      $d = "$Arch\$ap"; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d)); for ($z = 0; ; $z++) { try { [IO.File]::Move($tmpSrc, $d); break } catch { if ($z -ge 20) { throw }; Start-Sleep -Milliseconds 500 } }
      [IO.File]::SetCreationTimeUtc($d, $fi.CreationTimeUtc); [IO.File]::SetLastWriteTimeUtc($d, $fi.LastWriteTimeUtc)
      [void]$paths.Add($ap); $known[$h1] = $ap; $new++; $newB += $fi.Length
      $fo.WriteLine((@($ap, $fi.Length, $h1, $r.Source, $fi.LastWriteTime.ToString('s')) | % { Q $_ }) -join ',')
      $ko.WriteLine((@($DriveName, $r.Source, $fi.Length, $fi.LastWriteTime.ToString('s'), $h1, 'copied', $ap) | % { Q $_ }) -join ',')
      $lg.WriteLine("OK`t$($r.Source)`t$h1`t$ap")
      if ($new % 200 -eq 0) { $fo.Flush(); $ko.Flush(); $lg.Flush(); [IO.File]::WriteAllText("$Out\import_progress.txt", "$new copied ($([math]::Round($newB/1GB,1)) GB), row $i of $($s.Count), $(((Get-Date)-$t0).ToString('hh\:mm\:ss'))") }
    } catch { $fail++; if ($tmpSrc) { Remove-Retry $tmpSrc }; $lg.WriteLine("FAIL`t$($r.Source)`t$($_.Exception.Message -replace '\s+',' ')") }
  }
} finally { foreach ($w in $fo, $ko, $lg) { if ($w) { $w.Close() } } }
if ($DryRun) { $plan | Export-Csv "$Out\plan.csv" -NoTypeInformation -Encoding UTF8 }
$msg = '{0}new: {1} files, {2:N2} GB. duplicates: {3}. held for decision: {4} files, {5:N2} GB. failures: {6}' -f ($(if ($DryRun) { '[dry run] ' } else { '' })), $new, ($newB / 1GB), $dup, $held, ($heldB / 1GB), $fail
if (-not $DryRun) { [IO.File]::WriteAllText("$Out\import_progress.txt", "DONE $msg") }
$msg

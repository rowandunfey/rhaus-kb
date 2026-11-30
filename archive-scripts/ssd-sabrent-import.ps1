#Requires -Version 7
# Import the Sabrent 500 GB SATA SSD into D:\Archive. Run from an ELEVATED PowerShell 7 (pwsh) window.
# E: is only read (the disk is marked read-only). For each "check" row in data\ssd-sabrent-500\manifest.csv:
#   - SHA-256 the source file
#   - if that checksum is already in the archive catalog: record it as a duplicate, copy nothing
#   - otherwise copy it into D:\Archive\<ArchivePath>, re-read and verify the copy, keep the modified/created dates
#   - same destination name but different content: the new file gets " (alt 2)" (then alt 3, ...)
# Writes only NEW files under D:\Archive, appends to _Catalog\files.csv and known-copies.csv (backups made first).
# Resumable: a re-run skips rows already in the log. The second copy (T7 Shield) is done afterwards with copy-to-second-drive.ps1.
param([switch]$DryRun)
$ErrorActionPreference = 'Stop'
$o = "$PSScriptRoot\data\ssd-sabrent-500"; $A = 'D:\Archive'; $cat = "$A\_Catalog"
$drive = 'Sabrent SATA SSD 500GB DB9876543214E'
if ((Get-Disk -Number 2).FriendlyName -notlike '*SABRENT*') { throw 'Disk 2 is not the Sabrent SSD.' }
if (-not (Get-Disk -Number 2).IsReadOnly) { Set-Disk -Number 2 -IsReadOnly $true }

$stamp = Get-Date -Format 'yyyyMMdd-HHmm'
if (-not $DryRun) { Copy-Item "$cat\files.csv" "$cat\files_before_ssd_$stamp.csv"; Copy-Item "$cat\known-copies.csv" "$cat\known-copies_before_ssd_$stamp.csv" }
$byHash = @{}; $paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($f in Import-Csv "$cat\files.csv") { $byHash[$f.SHA256] = $f.ArchivePath; [void]$paths.Add($f.ArchivePath) }

$log = "$o\import_log.tsv"; $done = @{}
if (Test-Path $log) { foreach ($l in Get-Content $log) { $c = $l.Split("`t"); $done[$c[1]] = $c } }
$m = Import-Csv "$o\manifest.csv"
$filesOut = [IO.StreamWriter]::new("$cat\files.csv", $true, [Text.UTF8Encoding]::new($false))
$knownOut = [IO.StreamWriter]::new("$cat\known-copies.csv", $true, [Text.UTF8Encoding]::new($false))
function Q($s) { '"' + ($s -replace '"', '""') + '"' }
$buf = New-Object byte[] 4MB; $i = 0; $new = 0; $newB = [int64]0; $dup = 0; $fail = 0
try {
  foreach ($r in $m) {
    $i++
    if ($r.Action -ne 'check') {
      if (-not $DryRun -and -not $done.ContainsKey($r.Source)) {
        $knownOut.WriteLine((@($drive, $r.Source, $r.Bytes, $r.Modified, '', "left out ($($r.Reason))", '') | % { Q $_ }) -join ',')
        Add-Content $log "LEFT`t$($r.Source)"
      }
      continue
    }
    if ($done.ContainsKey($r.Source)) { continue }
    try {
      $s = $r.Source; $fi = [IO.FileInfo]::new($s)
      $h = (Get-FileHash -LiteralPath $s -Algorithm SHA256).Hash
      $mod = $fi.LastWriteTime.ToString('s')
      if ($byHash.ContainsKey($h)) {
        $dup++
        if (-not $DryRun) {
          $knownOut.WriteLine((@($drive, $s, $fi.Length, $mod, $h, 'duplicate of archived file', $byHash[$h]) | % { Q $_ }) -join ',')
          Add-Content $log "DUP`t$s`t$h`t$($byHash[$h])"
        }
        continue
      }
      # new content: choose a free destination name
      $ap = $r.ArchivePath; $n = 2
      while ($paths.Contains($ap) -or [IO.File]::Exists("$A\$ap")) {
        $ap = [IO.Path]::Combine([IO.Path]::GetDirectoryName($r.ArchivePath), [IO.Path]::GetFileNameWithoutExtension($r.ArchivePath) + " (alt $n)" + [IO.Path]::GetExtension($r.ArchivePath)); $n++
      }
      $new++; $newB += $fi.Length
      if ($DryRun) { "NEW  $ap"; $byHash[$h] = $ap; [void]$paths.Add($ap); continue }
      $d = "$A\$ap"; $tmp = "$d.PARTIAL"
      [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d))
      if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
      $in = [IO.FileStream]::new($s, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan)
      $out = [IO.FileStream]::new($tmp, 'CreateNew', 'Write', 'None', 4MB)
      try { while (($k = $in.Read($buf, 0, $buf.Length)) -gt 0) { $out.Write($buf, 0, $k) } } finally { $in.Close(); $out.Close() }
      $h2 = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash
      if ($h2 -ne $h) { [IO.File]::Delete($tmp); throw "verify mismatch" }
      [IO.File]::Move($tmp, $d)
      [IO.File]::SetCreationTimeUtc($d, $fi.CreationTimeUtc); [IO.File]::SetLastWriteTimeUtc($d, $fi.LastWriteTimeUtc)
      $filesOut.WriteLine((@($ap, $fi.Length, $h, $s, $mod) | % { Q $_ }) -join ','); $filesOut.Flush()
      $knownOut.WriteLine((@($drive, $s, $fi.Length, $mod, $h, 'copied', $ap) | % { Q $_ }) -join ','); $knownOut.Flush()
      Add-Content $log "OK`t$s`t$h`t$ap"
      $byHash[$h] = $ap; [void]$paths.Add($ap)
    } catch { $fail++; Add-Content $log "FAIL`t$($r.Source)`t$($_.Exception.Message)" }
    if ($i % 50 -eq 0) { Write-Progress -Activity 'SSD import' -Status "$i of $($m.Count)" -PercentComplete (100 * $i / $m.Count) }
  }
} finally { $filesOut.Close(); $knownOut.Close() }
"{0}new files: {1} ({2:N2} GB). Already in the archive: {3}. Failures: {4}. Log: {5}" -f ($(if ($DryRun) { '[dry run] ' } else { '' })), $new, ($newB / 1GB), $dup, $fail, $log

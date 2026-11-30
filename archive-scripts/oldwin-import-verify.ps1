#Requires -Version 7
# Verify the old Windows NVMe keepers pulled into D:\Archive (by oldwin-pull-to-d.sh) and add them to the catalog.
# For every plan row: the file must exist at D:\Archive\<archive_path>, have the planned size, and its SHA-256 (read back from D:)
# must equal the hash taken from the NVMe on the P50. Creation time is set from the NTFS source (btime.tsv). Only verified files
# are appended to files.csv; known-copies.csv gets every user-content file of the drive (copied / duplicate / left out).
# Backups of both catalog files are taken first. A file that fails is reported and NOT catalogued.
param([string]$Data = 'C:\Users\rowan\Documents\HDD_Archive\data\p50-oldwin-nvme', [switch]$DryRun)
$ErrorActionPreference = 'Stop'
$Arch = 'D:\Archive'; $cat = "$Arch\_Catalog"
$DriveName = 'P50 Samsung 950 PRO 512GB S2GMNXAH301687F (old Windows)'
$SrcRoot = 'nvme1n1p4:\'
function Q($v) { '"' + ("$v" -replace '"', '""') + '"' }
function SrcPath($rel) { $SrcRoot + ($rel -replace '/', '\') }
$plan = Import-Csv "$Data\plan.tsv" -Delimiter "`t"
$bt = @{}; foreach ($l in [IO.File]::ReadLines("$Data\btime.tsv")) { $c = $l.Split("`t", 2); $bt[$c[1]] = [int64]$c[0] }
$known = @{}; foreach ($f in Import-Csv "$cat\files.csv") { $known[$f.SHA256] = $f.ArchivePath }
$ok = [Collections.Generic.List[object]]::new(); $bad = [Collections.Generic.List[string]]::new(); $okB = [int64]0
foreach ($r in $plan) {
  $d = "$Arch\$($r.archive_path)"
  if (-not [IO.File]::Exists($d)) { $bad.Add("MISSING`t$($r.archive_path)"); continue }
  $fi = [IO.FileInfo]::new($d)
  if ($fi.Length -ne [int64]$r.size) { $bad.Add("SIZE $($fi.Length) != $($r.size)`t$($r.archive_path)"); continue }
  $h = (Get-FileHash -LiteralPath $d -Algorithm SHA256).Hash
  if ($h -ne $r.sha256) { $bad.Add("HASH`t$($r.archive_path)"); continue }
  if ($known.ContainsKey($h)) { $bad.Add("ALREADY CATALOGUED as $($known[$h])`t$($r.archive_path)"); continue }
  if (-not $DryRun -and $bt.ContainsKey($r.src_rel) -and $bt[$r.src_rel] -gt 0) { $fi.CreationTimeUtc = [DateTimeOffset]::FromUnixTimeSeconds($bt[$r.src_rel]).UtcDateTime }
  $ok.Add([pscustomobject]@{AP = $r.archive_path; Bytes = $fi.Length; H = $h; Src = (SrcPath $r.src_rel); Mod = $fi.LastWriteTime.ToString('s') }); $okB += $fi.Length
}
$bad | Set-Content "$Data\verify-d-problems.txt"
"verified on D: $($ok.Count) of $($plan.Count) files, $([math]::Round($okB/1GB,2)) GiB; problems: $($bad.Count)"
if ($DryRun -or $bad.Count) { if ($bad.Count) { 'Catalog NOT updated: fix the problems first.' }; return }
$st = Get-Date -Format 'yyyyMMdd-HHmm'
Copy-Item "$cat\files.csv" "$cat\files_before_oldwin_$st.csv"; Copy-Item "$cat\known-copies.csv" "$cat\known-copies_before_oldwin_$st.csv"
$enc = [Text.UTF8Encoding]::new($false)
$fo = [IO.StreamWriter]::new("$cat\files.csv", $true, $enc); $ko = [IO.StreamWriter]::new("$cat\known-copies.csv", $true, $enc)
try {
  $copied = @{}
  foreach ($x in $ok) { $fo.WriteLine((@($x.AP, $x.Bytes, $x.H, $x.Src, $x.Mod) | % { Q $_ }) -join ','); $copied[$x.H] = $x.AP }
  $keepSet = @{}; foreach ($r in $plan) { $keepSet[$r.src_rel] = $r.archive_path }
  $junk = @{}; foreach ($l in [IO.File]::ReadLines("$Data\new-unique.tsv") | Select -Skip 1) { $c = $l.Split("`t"); $junk[$c[4]] = $c[0] }   # by hash, so in-drive duplicates get the same reason
  $n = 0
  foreach ($l in [IO.File]::ReadLines("$Data\oldwin-nvme-manifest.tsv")) {
    $c = $l.Split("`t", 5); if ($c[0] -ne 'keep') { continue }   # OS / programs / caches are not listed individually
    $rel = $c[4]; $h = $c[1]; $mod = $c[3]
    if ($keepSet.ContainsKey($rel)) { $s = 'copied'; $ap = $keepSet[$rel] }
    elseif ($known.ContainsKey($h)) { $s = 'duplicate of archived file'; $ap = $known[$h] }
    elseif ($copied.ContainsKey($h)) { $s = 'duplicate of archived file'; $ap = $copied[$h] }
    elseif ($c[2] -eq '0') { $s = 'left out (empty)'; $ap = '' }
    elseif ($junk.ContainsKey($h) -and $junk[$h]) { $s = "left out ($($junk[$h]))"; $ap = '' }
    else { $s = 'left out (software / settings)'; $ap = '' }
    $ko.WriteLine((@($DriveName, (SrcPath $rel), $c[2], $mod, $h, $s, $ap) | % { Q $_ }) -join ','); $n++
  }
  "known-copies rows added: $n"
} finally { $fo.Close(); $ko.Close() }
"files.csv rows added: $($ok.Count)"

# Second copy: D:\Archive -> <Target>\Archive. D: is only read. Every copied file is re-read and must match the
# SHA-256 recorded in D:\Archive\_Catalog\files.csv; created/modified dates are kept. Resumable (skips files already OK in the log).
param([Parameter(Mandatory)][string]$Target, [string]$Src = 'D:\Archive', [string]$Log = "$PSScriptRoot\data\second_copy_log.tsv", [string]$Progress = "$PSScriptRoot\data\second_copy_progress.txt")
$want = @{}; foreach ($f in (Import-Csv "$Src\_Catalog\files.csv")) { $want[$f.ArchivePath] = $f.SHA256 }
$files = [IO.Directory]::GetFiles($Src, '*', 'AllDirectories') | ForEach-Object { $_.Substring($Src.Length + 1) } | Sort-Object
$done = [Collections.Generic.HashSet[string]]::new(); if (Test-Path $Log) { foreach ($l in [IO.File]::ReadLines($Log)) { $c = $l.Split("`t"); if ($c[0] -eq 'OK') { [void]$done.Add($c[1]) } } }
$total = [int64]0; foreach ($r in $files) { $total += ([IO.FileInfo]::new("$Src\$r")).Length }
$sw = [IO.StreamWriter]::new($Log, $true, [Text.Encoding]::UTF8); $buf = New-Object byte[] 4MB
$i = 0; $bytes = [int64]0; $fail = 0; $t0 = Get-Date; $root = Join-Path $Target 'Archive'
foreach ($r in $files) {
  $i++; $s = "$Src\$r"; $fi = [IO.FileInfo]::new($s); $L = $fi.Length
  if ($done.Contains($r)) { $bytes += $L; continue }
  $d = Join-Path $root $r; $tmp = "$d.PARTIAL"; $in = $null; $out = $null
  try {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d))
    if ([IO.File]::Exists($d)) { throw "destination already exists" }
    if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    $in = [IO.FileStream]::new($s, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan)
    $out = [IO.FileStream]::new($tmp, 'CreateNew', 'Write', 'None', 4MB)
    $hs = [Security.Cryptography.IncrementalHash]::CreateHash('SHA256')
    while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $hs.AppendData($buf, 0, $n); $out.Write($buf, 0, $n) }
    $in.Close(); $in = $null; $out.Close(); $out = $null
    $h1 = [Convert]::ToHexString($hs.GetHashAndReset())
    $v = [IO.FileStream]::new($tmp, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan)
    try { $h2 = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($v)) } finally { $v.Close() }
    if ($h1 -ne $h2) { throw "verify mismatch (copy differs from what was read)" }
    if ($want.ContainsKey($r) -and $want[$r] -ne $h1) { throw "D: copy differs from catalog checksum" }
    [IO.File]::Move($tmp, $d)
    [IO.File]::SetCreationTimeUtc($d, $fi.CreationTimeUtc); [IO.File]::SetLastWriteTimeUtc($d, $fi.LastWriteTimeUtc)
    $sw.WriteLine("OK`t$r`t$L`t$h1"); $bytes += $L
  } catch {
    if ($in) { $in.Close() }; if ($out) { $out.Close() }
    $fail++; $sw.WriteLine("FAIL`t$r`t$L`t$($_.Exception.Message -replace '\s+',' ')")
  }
  $sw.Flush()
  if ($i % 10 -eq 0) { [IO.File]::WriteAllText($Progress, ("RUNNING | {0:N0} / {1:N0} files | {2:N1} / {3:N1} GB copied+verified | {4:N0} MB/s | {5} failed | {6}" -f $i, $files.Count, ($bytes/1GB), ($total/1GB), (($bytes/1MB)/[math]::Max(1,((Get-Date)-$t0).TotalSeconds)), $fail, (Get-Date -Format T))) }
}
$sw.Close()
[IO.File]::WriteAllText($Progress, ("DONE | {0:N0} files | {1:N1} GB copied+verified | {2} failed | {3}" -f $files.Count, ($bytes/1GB), $fail, (Get-Date -Format T)))

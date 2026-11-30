# Re-reads every file of a copy of the archive and checks it against D:\Archive\_Catalog\files.csv (checksum, size, modified date).
# Only reads. Usage: .\verify-copy.ps1 -Root G:\Archive
param([Parameter(Mandatory)][string]$Root, [string]$Out = "$PSScriptRoot\data\verify_$((Split-Path $Root -Qualifier).TrimEnd(':'))_$(Get-Date -Format yyyyMMdd-HHmm).tsv")
$cat = Import-Csv 'D:\Archive\_Catalog\files.csv'
$sw = [IO.StreamWriter]::new($Out, $false, [Text.Encoding]::UTF8)
$ok = 0; $bad = 0; $miss = 0; $i = 0; $t0 = Get-Date; $bytes = [int64]0
foreach ($c in $cat) {
  $i++; $p = Join-Path $Root $c.ArchivePath; $fi = [IO.FileInfo]::new($p)
  if (-not $fi.Exists) { $miss++; $sw.WriteLine("MISSING`t$($c.ArchivePath)"); continue }
  try { $fs = [IO.FileStream]::new($p, 'Open', 'Read', 'Read', 4MB, [IO.FileOptions]::SequentialScan); try { $h = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($fs)) } finally { $fs.Close() } }
  catch { $bad++; $sw.WriteLine("READERR`t$($c.ArchivePath)`t$($_.Exception.Message -replace '\s+',' ')"); continue }
  $dateOk = [math]::Abs(($fi.LastWriteTime - [datetime]$c.Modified).TotalSeconds) -lt 2
  if ($h -eq $c.SHA256 -and $fi.Length -eq [int64]$c.Bytes -and $dateOk) { $ok++ } else { $bad++; $sw.WriteLine("BAD`t$($c.ArchivePath)`thash=$($h -eq $c.SHA256) size=$($fi.Length -eq [int64]$c.Bytes) date=$dateOk") }
  $bytes += $fi.Length
  if ($i % 200 -eq 0) { Write-Progress -Activity "Verifying $Root" -Status ("{0:N0}/{1:N0}  {2:N0} GB  {3:N0} MB/s" -f $i, $cat.Count, ($bytes/1GB), (($bytes/1MB)/((Get-Date)-$t0).TotalSeconds)) -PercentComplete (100*$i/$cat.Count) }
}
$sw.Close()
$extra = @([IO.Directory]::GetFiles($Root, '*', 'AllDirectories') | Where-Object { $_ -notlike "$Root\_Catalog\*" }).Count - $cat.Count
"VERIFIED $Root : ok=$ok bad=$bad missing=$miss extra_files=$extra  ({0:N1} GB, {1:N0} min)  details: $Out" -f ($bytes/1GB), ((Get-Date)-$t0).TotalMinutes

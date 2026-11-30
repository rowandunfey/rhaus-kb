# Read-only inventory of the Sabrent-enclosure SATA SSD (Windows disk 2, E:).
# Run from an ELEVATED PowerShell. It copies nothing and changes no files.
# The only change it makes: it marks disk 2 read-only on this PC, so Windows stops writing to it.
#   (Undo later with:  Set-Disk -Number 2 -IsReadOnly $false)

$disk = Get-Disk -Number 2
if ($disk.FriendlyName -notlike '*SABRENT*') { throw "Disk 2 is '$($disk.FriendlyName)', not the Sabrent SSD. Stopping." }

$out = 'C:\Users\rowan\OneDrive\Documents\HDD_Archive\data\ssd-sabrent-500'
New-Item -ItemType Directory -Force $out | Out-Null

Set-Disk -Number 2 -IsReadOnly $true

# Health counters (need admin)
Get-PhysicalDisk -DeviceNumber 2 | Get-StorageReliabilityCounter | Format-List * | Out-File "$out\reliability.txt"
Get-PhysicalDisk -DeviceNumber 2 | Format-List * | Out-File "$out\physicaldisk.txt"

# Full file listing with backup privilege (/B reads past the old profile's permissions). /L = list only, nothing is copied.
robocopy E:\ "$out\_nonexistent_dest" /E /L /B /BYTES /NJH /NC /NDL /FP /TS /XJ /R:0 /W:0 /UNILOG:"$out\listing-all.txt" | Out-Null

# Size of each folder in the old user profiles
foreach ($u in 'Rowan Dunfey','Rowan') {
  robocopy "E:\Users\$u" "$out\_nonexistent_dest" /E /L /B /BYTES /NJH /NJS /NC /NDL /FP /XJ /R:0 /W:0 /UNILOG:"$out\profile-$($u -replace ' ','_').txt" | Out-Null
}

"Done. Results are in $out"

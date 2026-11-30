# Builds the import manifest for the Sabrent 500 GB SATA SSD from the read-only listing. Reads only; writes data\ssd-sabrent-500\manifest.csv.
# Every file in E:\Users\Rowan Dunfey gets a row: Action = check (hash, then copy if new) or leave (with the reason).
$o = "$PSScriptRoot\data\ssd-sabrent-500"
$P = 'E:\Users\Rowan Dunfey\'
$other = 'Other\VR PC SATA SSD (2015-2017)'
$rows = foreach ($l in Get-Content "$o\listing-all.txt") {
  if ($l -match '^\s+(\d+)\s+(\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2})\s+(E:\\Users\\Rowan Dunfey\\.+)$') { [pscustomobject]@{Size=[int64]$matches[1]; Modified=$matches[2]; Path=$matches[3]} }
}
$junkExt = '.exe','.dll','.msi','.tmp','.dl_','.bin','.lnk','.url','.etl','.bak','.blf','.regtrans-ms','.itc2','.ini','.bat','.diagcab','.cfa','.file'
$out = foreach ($r in $rows) {
  $rel = $r.Path.Substring($P.Length); $ext = [IO.Path]::GetExtension($rel).ToLower(); $act = 'check'; $why = ''; $dest = ''
  switch -Regex ($rel) {
    '^(AppData|Tracing|Searches|Favorites|Contacts|Links|Intel|Saved Games)\\'  { $act='leave'; $why='app data / system'; break }
    '^NTUSER|^ntuser'                                                         { $act='leave'; $why='registry hive'; break }
    '^Documents\\(My Games|Rockstar Games|The Crew|The Witcher 3|Overwatch|Battlefield 4|Telltale Games|STAR WARS Battlefront.*|Mirrors Edge.*|Rise of the Tomb Raider|Diablo III)\\' { $act='leave'; $why='game saves/settings'; break }
    '^Music\\iTunes\\iTunes Media\\(Movies|TV Shows)\\'                       { $act='leave'; $why='iTunes purchase (re-downloadable)'; break }
    '^Downloads\\(2L|2L-|Acid_Rap|Corsair|Archer|testdisk|win98boot|Metrolauncher|BLP)'  { $act='leave'; $why='public download / driver / tool'; break }
    '^Downloads\\(2L|ddrescue|Z68XPUD3|GW10App|213_ap)'                       { $act='leave'; $why='public download / driver / tool'; break }
    '^Desktop\\Z68XPUD3'                                                      { $act='leave'; $why='BIOS file'; break }
    '^(Desktop|Pictures)\\DCIM\\(.+)$'                                        { $dest = "2015\2015 DCIM card dump\$($matches[2])"; break }
    '^Documents\\Woods Studio Shots 160911\\(.+)$'                            { $dest = "2016\2016-09-11 Woods Studio Shots\$($matches[1])"; break }
    '^Documents\\XR2016_1_160909\\(.+)$'                                      { $dest = "2016\2016-09-09 XR2016 (Unity VR project)\$($matches[1])"; break }
    '^Desktop\\Pro4900\\(.+)$'                                                { $dest = "2016\2016-03 Epson Pro 4900 print files\$($matches[1])"; break }
    default                                                                   { $dest = "$other\$rel" }
  }
  if ($act -eq 'check' -and ($junkExt -contains $ext -or $r.Size -eq 0)) { $act='leave'; $why='installer / system / empty'; $dest='' }
  [pscustomobject]@{Action=$act; Reason=$why; Source=$r.Path; ArchivePath=$dest; Bytes=$r.Size; Modified=$r.Modified}
}
# Outside the profile, the only personal files are 3 Steam screenshots.
$ss = 'E:\Program Files (x86)\Steam\userdata\39943007\760\remote\311210\screenshots\'
$out = @($out) + @(foreach ($l in Get-Content "$o\listing-all.txt") {
  if ($l -match '^\s+(\d+)\s+(\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2})\s+(.+)$' -and $matches[3].StartsWith($ss) -and $matches[3] -notmatch '\\thumbnails\\') {
    [pscustomobject]@{Action='check'; Reason=''; Source=$matches[3]; ArchivePath="$other\Steam screenshots\$($matches[3].Substring($ss.Length))"; Bytes=[int64]$matches[1]; Modified=$matches[2]} }
})
$out | Export-Csv "$o\manifest.csv" -NoTypeInformation -Encoding UTF8
$out | Group Action, Reason | % { '{0,-45} {1,6} files {2,8:N2} GB' -f $_.Name, $_.Count, (($_.Group | Measure Bytes -Sum).Sum / 1GB) }
'--- check, by destination'
$out | ? Action -eq check | Group { ($_.ArchivePath -split '\\')[0..1] -join '\' } | % { '{0,-55} {1,6} files {2,8:N2} GB' -f $_.Name, $_.Count, (($_.Group | Measure Bytes -Sum).Sum / 1GB) }

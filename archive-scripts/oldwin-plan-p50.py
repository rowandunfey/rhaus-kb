#!/usr/bin/env python3
"""Plan the import of the old Windows NVMe keepers (runs ON the P50).
Reads new-unique.tsv (from oldwin-compare-p50.py), the manifest, and the catalog hashes (sha256 TAB archivepath).
Keepers = new-unique rows not flagged junk and not matching SOFT (software that looked personal).
Placement (archive paths use Windows separators):
  Pentax 1610-1709/NNN_MMDD -> YYYY/YYYY Pentax (Tivoli, Etna)/NNN_MMDD   (MM 10-12 = 2016, else 2017)
  everything else -> Other/P50 Windows NVMe (2016-2021)/<path under Users/rowan, or from the drive root>
Same name already taken (case-insensitive) -> ' (alt N)'.
Writes plan.tsv (sha256, size, mtime, src_rel, archive_path), files-from.txt, and a symlink tree STAGE for rsync -L."""
import collections, ntpath, os, re, sys
NEWU, MAN, CAT, OUTD, STAGE = sys.argv[1:6]
SRC = '/mnt/oldwin-ro'
BS = chr(92)
OTHER = 'Other' + BS + 'P50 Windows NVMe (2016-2021)'
SOFT = re.compile(r"CINEBENCH|/vpt8|/DRV_|/SW_|ROG-|ASUS|XG-STATION|R_Pegasus|R_WinDrv|Samsung_Magician|mSetup|SetupROG|djayPro|\.appx$|Square Enix|Project CARS|Overwatch|steamvr|Remote Assistance|AccountPictures|Users/Public/|/Links/|/Searches/|/Favorites/|\.url$|\.lnk$|/\.dropbox|Audible|Kindle|vorpX|h2testw|steam_appid|msrcIncident|guide_ajax", re.I)
cat = {}; taken = set()
for l in open(CAT, encoding='utf-8'):
    h, p = l.rstrip('\n').split('\t', 1); cat[h] = p; taken.add(p.lower())
# (No "next to archived files" placement here: on this drive the few archived matches per folder
#  pointed loose Downloads and Outbox files at unrelated archive folders. MAN is accepted but unused.)
rows = [l.rstrip('\n').split('\t') for l in open(NEWU, encoding='utf-8', errors='surrogateescape')][1:]
plan = []; why = collections.Counter()
for j, t, s, m, h, r in rows:
    if j or SOFT.search(r): continue
    p = r.split('/'); d = os.path.dirname(r); name = p[-1]
    mm = re.match(r'Users/rowan/Pictures/Pentax 1610-1709/(\d{3})_(\d{2})\d{2}/', r)
    if 'Pentax 1610-1709/' in r:
        y = ('2016' if int(mm.group(2)) >= 10 else '2017') if mm else m[:4]
        base = BS.join([y, y + ' Pentax (Tivoli, Etna)'] + p[4:]); why['Pentax -> ' + y] += 1
    else:
        sub = p[2:] if p[:2] == ['Users', 'rowan'] else p
        base = OTHER + BS + BS.join(sub); why['Other'] += 1
    ap = base; n = 2
    while ap.lower() in taken:
        stem, ext = os.path.splitext(base); ap = f'{stem} (alt {n}){ext}'; n += 1
    if ap != base: why['(alt N) renames'] += 1
    taken.add(ap.lower()); plan.append((h, s, m, r, ap))
with open(os.path.join(OUTD, 'plan.tsv'), 'w', encoding='utf-8', errors='surrogateescape') as f:
    f.write('sha256\tsize\tmtime\tsrc_rel\tarchive_path\n')
    for x in plan: f.write('\t'.join(x) + '\n')
os.makedirs(STAGE, exist_ok=False)
with open(os.path.join(OUTD, 'files-from.txt'), 'w', encoding='utf-8', errors='surrogateescape') as ff:
    for h, s, m, r, ap in plan:
        rel = ap.replace(BS, '/'); dst = os.path.join(STAGE, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True); os.symlink(os.path.join(SRC, r), dst); ff.write(rel + '\n')
print(len(plan), 'files', round(sum(int(x[1]) for x in plan) / 1e9, 2), 'GB')
for k, v in why.most_common(): print(f'  {v:5}  {k}')

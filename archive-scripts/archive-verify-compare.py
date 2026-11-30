#!/usr/bin/env python3
"""Compare the P50 archive copy's hashes against D:\\Archive (runs in WSL on RD-G16).
Reference: D:\\Archive\\_Catalog\\files.csv (SHA256 per file, 100% coverage checked 2026-11-29);
the _Catalog folder itself is not in the catalog, so those files are hashed from D: directly.
For every mismatch, the D: file is re-hashed too, to tell a bad D: file from a bad P50 copy.
Writes verify-mismatches.txt and prints a summary. Never copies or changes anything."""
import csv, hashlib, json, os, sys

BASE = '/mnt/c/Users/rowan/Documents/HDD_Archive/data/p50-copy'
P50 = sys.argv[1] if len(sys.argv) > 1 else os.path.join(BASE, 'p50-sha256.jsonl')
CAT = '/mnt/d/Archive/_Catalog/files.csv'
DROOT = '/mnt/d/Archive'
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(BASE, 'verify-mismatches.txt')

def sha(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(4 << 20), b''):
            h.update(b)
    return h.hexdigest().upper()

csv.field_size_limit(10**8)
ref = {}
with open(CAT, encoding='utf-8-sig', newline='') as f:
    for r in csv.DictReader(f):
        # NTFS stores Mac names' forbidden characters (" : * ? < > | \) as private-use U+F0xx;
        # WSL (and so rsync and the P50 copy) shows them as the real character. Map them the same way.
        p = r['ArchivePath'].replace('\\', '/')
        # Only characters NTFS forbids are translated; others (e.g. U+F025) stay private-use on both sides.
        p = ''.join(chr(ord(c) - 0xF000) if (ord(c) - 0xF000) in (0x22, 0x2A, 0x3A, 0x3C, 0x3E, 0x3F, 0x7C) else c for c in p)
        ref[p] = (int(r['Bytes']), r['SHA256'].upper())
for d, dirs, files in os.walk(os.path.join(DROOT, '_Catalog')):
    for fn in files:
        full = os.path.join(d, fn)
        ref[os.path.relpath(full, DROOT)] = (os.path.getsize(full), sha(full))

p50 = {}
with open(P50, encoding='utf-8') as f:
    for line in f:
        o = json.loads(line)
        p50[o['p']] = (o['s'], o['h'])

# Match names exactly first, then case-insensitively and Unicode-normalised (NTFS is case-insensitive;
# Mac-sourced names can be NFD), so naming differences are not reported as missing files.
import unicodedata
norm = lambda s: unicodedata.normalize('NFC', s).casefold()
p50_by_norm = {}
for p in p50:
    p50_by_norm.setdefault(norm(p), p)
renamed = 0
for p in list(ref):
    if p not in p50:
        q = p50_by_norm.get(norm(p))
        if q is not None and q not in ref:
            p50[p] = p50.pop(q); renamed += 1
print(f'name-normalised matches: {renamed}')
missing = [p for p in ref if p not in p50]
extra = [p for p in p50 if p not in ref]
bad = [p for p in ref if p in p50 and p50[p] != ref[p]]

lines = []
for p in sorted(bad):
    rs, rh = ref[p]; ps, ph = p50[p]
    dpath = os.path.join(DROOT, p)
    try:
        dh = sha(dpath) if os.path.exists(dpath) else 'MISSING-ON-D'
    except OSError as e:
        dh = 'ERROR ' + str(e)
    who = 'P50 copy differs' if dh == rh else ('D: differs from catalog too' if dh != ph else 'D: matches P50, catalog differs')
    lines.append(f'MISMATCH\t{p}\tsize ref={rs} p50={ps}\tref={rh}\tp50={ph}\tD_now={dh}\t{who}')
for p in sorted(missing):
    lines.append(f'MISSING_ON_P50\t{p}\tsize={ref[p][0]}')
for p in sorted(extra):
    lines.append(f'EXTRA_ON_P50\t{p}\tsize={p50[p][0]}')

with open(OUT, 'w', encoding='utf-8') as f:
    f.write(f'# P50 archive verify: ref files={len(ref)} p50 files={len(p50)} mismatched={len(bad)} missing={len(missing)} extra={len(extra)}\n')
    f.write('\n'.join(lines) + ('\n' if lines else ''))
print(f'ref={len(ref)} p50={len(p50)} mismatched={len(bad)} missing={len(missing)} extra={len(extra)}')
print('VERIFY ' + ('CLEAN' if not (bad or missing or extra) else 'PROBLEMS'))

#!/usr/bin/env python3
"""Compare the old Windows NVMe manifest with the archive catalog hashes (runs ON the P50).
Inputs: manifest TSV (class, sha256, size, mtime, rel) and catalog TSV (sha256, archivepath).
Writes <outdir>/new-unique.tsv, <outdir>/summary.txt."""
import collections, os, sys
MAN, CAT, OUTD = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUTD, exist_ok=True)
cat = {}
for line in open(CAT, encoding='utf-8'):
    h, p = line.rstrip('\n').split('\t', 1); cat[h] = p
EXT = {
 'photo': 'jpg jpeg png heic tif tiff dng cr2 cr3 nef arw pef raf orf rw2 psd psb gif bmp webp xmp',
 'video': 'mp4 mov avi mkv mts m2ts m4v wmv 3gp mpg mpeg insv lrf',
 'audio': 'mp3 wav flac aif aiff m4a ogg wma',
 'document': 'pdf doc docx xls xlsx ppt pptx txt md rtf pages key numbers csv odt eml',
 'creative project': 'skp c4d blend prproj aep ai indd lrcat als ableton fbx obj stl max ma mb unity unitypackage cos cocatalogdb',
 'archive': 'zip rar 7z tar gz',
 'installer/binary': 'exe msi dll iso img sys cab bin pak dat',
}
EXTMAP = {e: k for k, v in EXT.items() for e in v.split()}
def ftype(rel):
    e = os.path.splitext(rel)[1].lower().lstrip('.'); return EXTMAP.get(e, 'other')
JUNK = [
 ('documents/nintendo/contents/', 'game data (Switch SD contents)'),
 ('documents/epic games/', 'game data'), ('documents/my games/', 'game saves/config'), ('documents/saved games/', 'game saves/config'),
 ('documents/world of warcraft/', 'game saves/config'), ('documents/rockstar games/', 'game saves/config'),
 ('documents/heroes of the storm/', 'game saves/config'), ('documents/project cars 2/', 'game saves/config'),
 ('games/', 'game data'), ('gettingoverit', 'game data'), ('sonic utopia', 'game data'), ('downloads/cultist', 'game data'),
 ('appdata/roaming/', 'app data (Roaming)'), ('/node_modules/', 'node_modules'), ('/__pycache__/', 'cache'), ('/.git/', 'git internals'),
 ('/cache/', 'cache'), ('/caches/', 'cache'), ('/temp/', 'temp'), ('.lrdata/', 'Lightroom previews'),
 ('kon-boot', 'tools'), ('kon boot', 'tools'), ('scrapebox', 'tools'), ('raspbian', 'OS images'),
 ('octanebench', 'benchmarks'), ('cinema 4d r19', 'installer'), ('cs_windows_', 'installer'),
]
JUNK_TOP_PROFILE = {'.leonflix','.local','.obs32','intel','microsoftedgebackups','intelgraphicsprofiles','.qtwebengineprocess','.origin','ansel','hitman'}
def junk(rel):
    low = rel.lower()
    if low.startswith('temp/'): return 'temp'
    for k, why in JUNK:
        if k in low: return why
    parts = low.split('/')
    if len(parts) > 3 and parts[0] == 'users' and parts[2] in JUNK_TOP_PROFILE: return 'app data'
    t = ftype(rel)
    if t == 'installer/binary': return 'installer/binary'
    if os.path.splitext(low)[1] in ('.lrv', '.thm', '.tmp', '.log', '.skb') or low.endswith('~.skp'): return 'cache/temp'
    return ''
def area(rel):
    p = rel.split('/')
    if len(p) >= 3 and p[0] == 'Users':
        base = 'Users/' + p[1]
        if len(p) == 3: return base + ' (loose)'
        if len(p) == 4: return f'{base}/{p[2]} (loose)'
        return f'{base}/{p[2]}/{p[3]}'
    return p[0] if len(p) > 1 else '(root files)'
def top2(rel):
    p = rel.split('/'); return '/'.join(p[:3]) if p[0] == 'Users' else p[0]
G = 1e9
stats = collections.defaultdict(lambda: [0, 0])
def add(key, n): s = stats[key]; s[0] += 1; s[1] += n
seen = {}; new_rows = []; dup_in_set = [0, 0]; arch_where = collections.defaultdict(lambda: [0, 0])
arch_area = collections.defaultdict(lambda: [0, 0])
for line in open(MAN, encoding='utf-8', errors='surrogateescape'):
    cls, h, size, mt, rel = line.rstrip('\n').split('\t', 4); size = int(size)
    if cls.startswith('leave'):
        add(('leave', cls[6:]), size); continue
    if cls == 'error':
        add(('error', ''), 0); continue
    if size == 0: add(('keep', 'empty'), 0); continue
    if h in cat:
        add(('keep', 'archived'), size); a = cat[h].split(chr(92))[0]
        arch_where[a][0] += 1; arch_where[a][1] += size
        x = arch_area[area(rel)]; x[0] += 1; x[1] += size
        continue
    if h in seen:
        dup_in_set[0] += 1; dup_in_set[1] += size; continue
    seen[h] = rel
    j = junk(rel); new_rows.append((j, ftype(rel), size, mt, h, rel))
    add(('new', 'junk' if j else 'personal'), size)
with open(os.path.join(OUTD, 'new-unique.tsv'), 'w', encoding='utf-8', errors='surrogateescape') as f:
    f.write('junk\ttype\tsize\tmtime\tsha256\trel\n')
    for r in new_rows: f.write('\t'.join(str(x) for x in r) + '\n')
def table(title, d, n=None, key=lambda kv: -kv[1][1]):
    out = [f'\n## {title}', f'{"":60} {"files":>9} {"GB":>9}']
    items = sorted(d.items(), key=key)
    for k, (c, b) in items[:n] if n else items: out.append(f'{str(k)[:60]:60} {c:9,} {b/G:9.2f}')
    return '\n'.join(out)
o = []
o.append(table('Overall', {f'{a}: {b}': v for (a, b), v in stats.items()}))
o.append(f'\nduplicates within the new set (skipped): {dup_in_set[0]:,} files, {dup_in_set[1]/G:.2f} GB')
o.append(table('Already archived: by archive top folder', arch_where))
o.append(table('Already archived: by area on this drive', arch_area, 40))
for lbl, cond in (('personal', lambda r: not r[0]), ('junk', lambda r: r[0])):
    by_area = collections.defaultdict(lambda: [0, 0]); by_type = collections.defaultdict(lambda: [0, 0]); by_why = collections.defaultdict(lambda: [0, 0])
    for r in new_rows:
        if not cond(r): continue
        for d, k in ((by_area, area(r[5])), (by_type, r[1]), (by_why, r[0] or '-')):
            d[k][0] += 1; d[k][1] += r[2]
    o.append(table(f'NEW {lbl}: by area', by_area, 60))
    o.append(table(f'NEW {lbl}: by type', by_type))
    if lbl == 'junk': o.append(table('NEW junk: by reason', by_why))
yrs = collections.defaultdict(lambda: [0, 0])
for r in new_rows:
    if not r[0]: yrs[r[3][:4]][0] += 1; yrs[r[3][:4]][1] += r[2]
o.append(table('NEW personal: by modified year', yrs, key=lambda kv: kv[0]))
open(os.path.join(OUTD, 'summary.txt'), 'w').write('\n'.join(o) + '\n')
print('\n'.join(o))

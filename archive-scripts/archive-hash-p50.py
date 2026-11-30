#!/usr/bin/env python3
"""Hash every file of the P50 archive copy (runs ON the P50, as root).
Output: one JSON line per file {"p": relpath, "s": size, "h": sha256-upper}.
Run after dropping the page cache so reads come from the disk, not RAM."""
import hashlib, json, os, sys, time

ROOT = sys.argv[1] if len(sys.argv) > 1 else '/mnt/storage/data/archive'
OUT = sys.argv[2] if len(sys.argv) > 2 else '/root/archive-p50-sha256.jsonl'
PROG = OUT + '.progress'
BUF = 4 * 1024 * 1024

paths = []
for d, dirs, files in os.walk(ROOT):
    dirs.sort()
    for f in sorted(files):
        paths.append(os.path.join(d, f))
total = len(paths)
done = 0; nbytes = 0; t0 = time.time()
with open(OUT + '.tmp', 'w', encoding='utf-8', errors='surrogateescape') as out:
    for full in paths:
        rel = os.path.relpath(full, ROOT)
        h = hashlib.sha256()
        try:
            with open(full, 'rb', buffering=0) as fh:
                while True:
                    b = fh.read(BUF)
                    if not b:
                        break
                    h.update(b)
            size = os.path.getsize(full)
            out.write(json.dumps({'p': rel, 's': size, 'h': h.hexdigest().upper()}, ensure_ascii=True) + '\n')
            nbytes += size
        except OSError as e:
            out.write(json.dumps({'p': rel, 's': -1, 'h': 'ERROR ' + str(e)}, ensure_ascii=True) + '\n')
        done += 1
        if done % 500 == 0 or done == total:
            el = time.time() - t0
            with open(PROG, 'w') as p:
                p.write(f'{done}/{total} files, {nbytes/1e9:.1f} GB, {nbytes/1e6/max(el,1):.0f} MB/s, {el/60:.0f} min\n')
os.replace(OUT + '.tmp', OUT)
print(f'hashed {done} files, {nbytes} bytes')

#!/usr/bin/env python3
"""Read-only manifest of the P50's old Windows NVMe (runs ON the P50, as root).
Walks the read-only mount, classifies each file keep/leave (OS and program junk left out),
SHA-256s every keep file. Output TSV: class, sha256 (or '-'), size, mtime(ISO), relpath."""
import hashlib, os, re, sys, time
ROOT = sys.argv[1] if len(sys.argv) > 1 else '/mnt/oldwin-ro'
OUT = sys.argv[2] if len(sys.argv) > 2 else '/root/oldwin-nvme-manifest.tsv'
PROG = OUT + '.progress'
BUF = 4 * 1024 * 1024
LEAVE_TOP = {'windows','program files','program files (x86)','programdata','system volume information','$recycle.bin',
             '$sysreset','$windows.~ws','$winreagent','boot','recovery','config.msi','perflogs','inetpub','esd',
             'intel','nvidia','drivers','xboxgames','documents and settings','.bzvol'}
LEAVE_FILES = {'hiberfil.sys','pagefile.sys','swapfile.sys','bootmgr','bootnxt','dumpstack.log.tmp','msdia80.dll','.gamingroot'}
def classify(rel):
    parts = rel.split('/'); low = rel.lower(); top = parts[0].lower()
    if len(parts) == 1 and top in LEAVE_FILES: return 'leave:system file'
    if top in LEAVE_TOP: return 'leave:system / programs'
    if re.match(r'users/[^/]+/appdata/(local|locallow)/', low): return 'leave:appdata local (caches)'
    if re.match(r'users/[^/]+/(ntuser|usrclass)', low): return 'leave:registry hive'
    if re.match(r'users/(default|all users|default user)/', low): return 'leave:default profile'
    if low.endswith('/desktop.ini') or low.endswith('/thumbs.db'): return 'leave:system metadata'
    return 'keep'
paths = []
for d, dirs, files in os.walk(ROOT):
    dirs.sort()
    for f in sorted(files):
        full = os.path.join(d, f)
        if os.path.islink(full): continue
        paths.append(full)
total = len(paths); done = 0; nbytes = 0; t0 = time.time()
with open(OUT + '.tmp', 'w', encoding='utf-8', errors='surrogateescape') as out:
    for full in paths:
        rel = os.path.relpath(full, ROOT)
        try:
            st = os.stat(full); size = st.st_size
            mt = time.strftime('%Y-%m-%dT%H:%M:%S', time.localtime(st.st_mtime))
        except OSError as e:
            out.write(f'error\tERROR {e}\t-1\t-\t{rel}\n'); done += 1; continue
        cls = classify(rel); h = '-'
        if cls == 'keep':
            try:
                hh = hashlib.sha256()
                with open(full, 'rb', buffering=0) as fh:
                    while True:
                        b = fh.read(BUF)
                        if not b: break
                        hh.update(b)
                h = hh.hexdigest().upper(); nbytes += size
            except OSError as e:
                cls = 'error'; h = 'ERROR ' + str(e).replace('\t', ' ')
        out.write(f'{cls}\t{h}\t{size}\t{mt}\t{rel}\n')
        done += 1
        if done % 500 == 0 or done == total:
            el = time.time() - t0
            with open(PROG, 'w') as p:
                p.write(f'{done}/{total} files, {nbytes/1e9:.1f} GB hashed, {nbytes/1e6/max(el,1):.0f} MB/s, {el/60:.0f} min\n')
os.replace(OUT + '.tmp', OUT)
with open(PROG, 'a') as p: p.write('DONE\n')

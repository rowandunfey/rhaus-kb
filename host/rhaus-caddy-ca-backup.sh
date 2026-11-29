#!/bin/sh
# Nightly copy of the RHaus Home CA (Caddy's pki folder on LXC 110) to the WD backup disk.
# The folder holds the CA private keys: keep it root-only, never in git or anywhere new.
set -eu
DEST=/mnt/storage/backup/caddy-ca
KEEP=7
mountpoint -q /mnt/storage || { echo "/mnt/storage not mounted" >&2; exit 1; }
umask 077
mkdir -p "$DEST"; chmod 700 "$DEST"
OUT="$DEST/caddy-pki-$(date +%F).tar.gz"
TMP="$OUT.part"
pct exec 110 -- tar -C /opt/rhaus/caddy/data/caddy -czf - pki > "$TMP"
# Sanity check: the archive must contain the root cert and key.
tar -tzf "$TMP" | grep -q 'pki/authorities/local/root.key'
mv "$TMP" "$OUT"; chmod 600 "$OUT"
ls -1t "$DEST"/caddy-pki-*.tar.gz | tail -n +$((KEEP+1)) | xargs -r rm -f
echo "saved $OUT"

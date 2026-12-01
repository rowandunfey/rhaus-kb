#!/bin/bash
# roon-nudge: make Roon notice music written by other machines.
# Roon (VM 101) reads the pool over NFS. inotify only reports changes made on
# this VM, so albums written by Album Scout/slskd (VM 102) or Lidarr (P50) are
# missed. Every run finds folders changed since the last run, then creates and
# deletes a hidden file in each one and in every folder above it. That local
# event makes Roon rescan any folder it is watching. Folder dates are put back
# afterwards so the nudge does not trigger itself.
set -euo pipefail
ROOT=/mnt/music/artists
STATE=/var/lib/roon-nudge/last
SETTLE=60            # leave folders alone until they have been quiet this long
NUDGE=.rhaus-nudge

exec 9>/run/roon-nudge.lock
flock -n 9 || exit 0
mkdir -p "$(dirname "$STATE")"
[ -d "$ROOT" ] || { echo "library not mounted"; exit 0; }

now=$(date +%s)
cut=$((now - SETTLE))
prev=$(cat "$STATE" 2>/dev/null || echo $((cut - 3600)))
[ "$prev" -lt "$cut" ] || exit 0

declare -A want=()
while IFS= read -r -d '' d; do
  while :; do
    want["$d"]=1
    [ "$d" = "$ROOT" ] && break
    d=$(dirname "$d")
    case "$d" in "$ROOT"*) ;; *) break ;; esac
  done
done < <(find "$ROOT" -name '.*' -prune -o -newermt "@$prev" ! -newermt "@$cut" \
           \( -type d -printf '%p\0' -o -printf '%h\0' \))
# Files count as well as folders: a changed file stands for the folder holding
# it. This catches a file that finished writing after its folder's date was set,
# and a file that landed on a lower mergerfs disk, where getattr=ff can show
# another disk's (older) folder date.

ref=$(mktemp)
trap 'rm -f "$ref"' EXIT
count=0
# deepest folders first, so each parent's date is saved after its child's nudge
while IFS= read -r d; do
  [ -n "$d" ] || continue
  # A folder that is gone or not writable must not stop the run: under set -e
  # the state file would never move on and the same window would retry forever.
  touch -r "$d" "$ref" 2>/dev/null || { echo "skip, gone: $d"; continue; }
  if : > "$d/$NUDGE" 2>/dev/null; then
    rm -f "$d/$NUDGE" || echo "could not remove $d/$NUDGE"
    touch -m -r "$ref" "$d" || echo "could not restore date: $d"
    count=$((count + 1))
    echo "nudged: ${d#"$ROOT"}/"
  else
    echo "cannot write in: $d"
  fi
done < <(for d in "${!want[@]}"; do printf '%s\t%s\n' "$(tr -cd / <<<"$d" | wc -c)" "$d"; done | sort -rn | cut -f2-)

echo "$cut" > "$STATE"
[ "$count" -eq 0 ] || echo "nudged $count folder(s)"

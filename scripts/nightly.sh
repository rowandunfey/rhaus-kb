#!/bin/sh
# Nightly KB refresh on LXC 110: pull notes, regenerate live pages, build the site, commit and push.
set -eu
cd /opt/rhaus
if git remote get-url origin >/dev/null 2>&1; then
  git pull --rebase --autostash -q || echo "git pull failed; continuing with local copy" >&2
fi
python3 scripts/refresh.py
docker run --rm -e NO_MKDOCS_2_WARNING=1 -v /opt/rhaus/kb:/docs squidfunk/mkdocs-material:latest build --clean --quiet
git add -A
if ! git diff --cached --quiet; then
  git commit -q -m "KB refresh $(date +%F)"
  if git remote get-url origin >/dev/null 2>&1; then
    git push -q origin main || echo "git push failed" >&2
  fi
fi

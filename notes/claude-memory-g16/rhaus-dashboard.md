---
name: rhaus-dashboard
description: "RHaus dashboard + KB on LXC 110 (192.168.4.42): Homepage, MkDocs KB, nightly refresh, GitHub repo rhaus-kb"
metadata:
  node_type: memory
  type: project
  originSessionId: 61ef0f09-61f5-4fb6-912f-af43cb8442a4
  modified: 2026-11-29T04:17:47.513Z
---

Built 2026-11-28 with Rowan's OK. LXC 110 "rhaus" on P50, Debian 13, 1 core/1 GB/8 GB, DHCP 192.168.4.42
(MAC BC:24:11:75:18:32; Rowan asked to reserve it in eero), onboot, startup order=9. Docker inside.
/opt/rhaus = git clone of private GitHub repo rowandunfey/rhaus-kb (push via LXC deploy key /root/.ssh/rhaus_kb_deploy;
Rowan's PAT can NOT see this repo). Contents: compose.yaml (Homepage + Caddy :80; Caddy serves /kb/ from kb/site),
homepage/config/*.yaml, kb/ (MkDocs Material, docs/live/ generated), scripts/refresh.py + nightly.sh,
systemd rhaus-refresh.timer (04:00 ET). Keys: /opt/rhaus/secrets.env (HOMEPAGE_VAR_* names, mode 600, gitignored).
Working copy of the source also at C:\Users\rowan\OneDrive\Desktop\RHaus Project\rhaus (not a git clone; LXC/GitHub is authoritative).
Jellyfin 12 widget needs `version: 2`. Homepage logs full API URLs (Jellyfin key) in docker logs on the LXC.
The KB Claude Doc (3Wp6T5popzAnuMsZ3CRQMM) is now a frozen snapshot pointing here.
Related: [[home-network-inventory]] [[storage-archive]]

**Why:** future threads maintain the dashboard/KB. **How to apply:** edit notes in the repo, never put secrets in it; run nightly.sh to rebuild.

Status tiles BUILT 2026-11-28 ~21:10 ET (Rowan said yes to all 5): P50 /usr/local/sbin/rhaus-status.py + rhaus-status.timer (*:00/15) writes host.json (space, backups per guest, last vzdump task, host backup file times, mover/host-backup systemd runs, incomplete size, SMART) and `pct push`es it to LXC 110 /opt/rhaus/status/ (gitignored). LXC scripts/status.py + rhaus-status.timer (*:02/15) adds HA sensor.backup_last_successful_automatic_backup (HA /api/hassio/* = 401 with token), applies thresholds (top of status.py: 36h backups, SSD 75%, incomplete 300 GB, backup disk 85%, guests missing from server.md table) -> summary.json. Caddy serves /status/; Homepage "Status" group: Needs attention (customapi dynamic-list), Backups, Storage pool tiles via http://caddy/status/summary.json. refresh.py imports status for Needs attention / Storage pool / Backups sections. Refresh timer now 05:30. Copies of host scripts in repo host/. Runbook has "Status tiles" + "Keeping the KB current" sections.
Open: HA backup sensors "unknown" incl. next scheduled (11-28); verify after its 02:00 run. usenet/incomplete was 87 GB on 11-28 21:00 (not 430; jobs completed, media 510 GB).
.local names BUILT 2026-11-28 ~23:10 ET: avahi-daemon on LXC 110 (host-name=rhaus, eth0 only) + avahi-alias@<name>.service per name -> .42; Caddy `http://<name>.local` blocks. homeassistant.local and pihole.local are announced by those devices themselves, so never publish them. proxmox.local only redirects (PVE login cookie is Secure). Details in KB network.md. rhaus-refresh.service needed Environment=HOME=/root for git. eero DHCP renames the LXC's kernel hostname to bc2411751832 (cosmetic).
Standing rule (Rowan approved 2026-11-28): any thread that changes the setup adds a changelog line and updates the related KB page in the same commit.

HTTPS BUILT 2026-11-29 ~17:40 ET (KB commit 9c41c85): Caddy internal CA "RHaus Home Root CA" (to 2036-10-07, SHA-256 ED:51:7F:E9...4A:9F), Caddy /data bind-mounted at /opt/rhaus/caddy/data (gitignored, mode 700). All RHaus names on http AND https, no redirect; proxmox.local now reverse-proxies PVE (http -> https redirect). Cert page http://rhaus.local/cert/ (/opt/rhaus/cert). Homepage hrefs https (HA, pihole.local stay http). P50 rhaus-caddy-ca-backup.timer 02:20 -> /mnt/storage/backup/caddy-ca keep 7. Git Bash curl is Schannel: needs --ssl-no-revoke. Cert NOT yet installed on RD-G16/Mac/iPhone (needs Rowan's click). KB page kb/docs/https.md.

# Backups and rebuild

What is backed up, where, and how to rebuild the P50 from those backups. Local backups sit on the WD disk in the P50. The archive and the server backups also go offsite every night to a HostBrr storage box, encrypted with restic.
{ .kb-lead }

!!! warning "Keep the restic password safe"
    The offsite copy can't be read without `RESTIC_PASSWORD` (in the Windows PC's `secrets.env`, and on the P50 in `/root/.config/restic/password`). If the P50 and the PC are both lost, so is the offsite backup, unless the password is also in Bitwarden. Keep a copy there.

No secrets belong on this page or anywhere in this repo. Where a key or password is needed, the page names the entry in the Windows PC's `C:\Users\rowan\.rhaus\secrets.env` that holds it.

## What gets backed up

| What | How | Where | When |
| --- | --- | --- | --- |
| Home Assistant | HA automatic backup, encrypted (key `HA_BACKUP_KEY`), keeps 3 | Inside VM 100, so also in its vzdump | Daily 02:00 |
| P50 host config | `/usr/local/sbin/rhaus-host-backup.sh` (timer `rhaus-host-backup.timer`), keeps 90 days | `/mnt/storage/backup/host/`, and offsite | Nightly 02:15 |
| Pi-hole (.48) | Teleporter export, same script | `/mnt/storage/backup/host/`, and offsite | Sundays 02:15 |
| Roon database | Roon's own scheduled backup (Settings, Backups), keeps Roon's default set. Path in Roon: `/mnt/music/Roon Database Backups/RoonBackups`, which on VM 101 is an NFS mount of the P50 folder (not the music pool) | `/mnt/storage/backup/roon/`, and offsite | Daily 03:00 |
| Home HTTPS CA key (Caddy `pki` on LXC 110) | `/usr/local/sbin/rhaus-caddy-ca-backup.sh` (timer `rhaus-caddy-ca-backup.timer`), keeps 7. Also inside LXC 110's vzdump | `/mnt/storage/backup/caddy-ca/` (folder 700, files 600), and offsite | Nightly 02:20 |
| All 13 guests (VMs 100-102, LXCs 103-112) | Proxmox job `nightly-guests`: vzdump, snapshot mode, zstd | Proxmox storage `backup` = `/mnt/storage/backup/dump/`. The newest night also goes offsite | Nightly 02:30 |
| Photo archive | Third copy on the P50 (`/mnt/slow/archive`, on the WD disk). Master is `D:\Archive` on RD-G16, second copy on the T7. See [Storage and archive](storage.md) | P50, offsite, and Backblaze from RD-G16 | Offsite nightly |
| Archive records (drive consolidation manifests) | One-off copy, refreshed by hand | `/mnt/storage/backup/hdd-archive-records/`, and offsite | Nightly offsite |
| Offsite copy | restic over rclone (encrypted FTP) to the HostBrr box. See [Offsite copy](#offsite-copy) | HostBrr `ftpus1.hostypanel.com`, repo `p50-restic` | Nightly 03:00 |
| RD-G16 (Windows PC), incl. `D:\Archive` | Backblaze Computer Backup, continuous. Covers `C:` and `D:`. Backblaze skips some file types by default (`exe`, `dll`, `iso`, `log`, `vmdk` and others) | Backblaze | Continuous |
| This KB and dashboard | Git, `rowandunfey/rhaus-kb` | GitHub | Nightly 05:30 push |
| Secrets (`C:\Users\rowan\.rhaus`) | *To do: encrypted archive* | | |

Guest retention on the WD disk: 7 daily, 4 weekly, 3 monthly (set on the `backup` storage).

The host archives include `/root/.ssh` and Tailscale state, so `/mnt/storage/backup/host` is root-only (mode 700). Offsite they are inside the encrypted restic repo.

**Not backed up, on purpose:** music, movies and TV in the pool (`/mnt/pool/media`). They can be downloaded again, and the app databases (in the guest backups) record what you have. LXC bind mounts are never included in vzdump. Your own DJ sets and mixes are in the archive (`Other/RD Backup Drive (2014-2016)/rowandunfey/Music`: Traktor recordings, Sets, DJ Tracks), so they are backed up.

## Offsite copy

A restic repository on a 4 TB HostBrr storage box, managed in **Backrest** at [backups.local](https://backups.local/) (see [Backrest](#backrest)). restic encrypts everything before it leaves the P50. The box only offers FTP, so restic talks to it through rclone with explicit TLS (FTPS).

| Setting | Value |
| --- | --- |
| Box | HostBrr storage, DirectAdmin account `rhausbac` on `ftpus1.hostypanel.com`, FTPS port 21. Web panel on port 2222 |
| Repo | `rclone:hostbrr:p50-restic` (restic repo format 2, compressed) |
| Script | `/usr/local/sbin/rhaus-offsite-backup.sh`, run by `rhaus-offsite-backup.timer` at 03:00 (Persistent) |
| Set "dumps" | Newest vzdump set only (files in `/mnt/storage/backup/dump` from the last 22 hours). Keeps the last 7 |
| Set "files" | `/mnt/slow/archive`, `/mnt/storage/backup/roon`, `host`, `caddy-ca`, `hdd-archive-records`. Keeps 7 daily, 4 weekly, 12 monthly |
| Order | Waits for vzdump to finish, then dumps, then files, then `forget` and `prune` |
| Check | `/usr/local/sbin/rhaus-offsite-check.sh`, `rhaus-offsite-check.timer` Sundays 12:00. Re-downloads a quarter of the data each week (`--read-data-subset`, ISO week mod 4), so all of it is re-read monthly. This matters because the P50 has had RAM bit flips |
| Settings | `/root/.config/restic/env` (no secrets; copy in `host/restic-env.example`): repo, password file, cache `/var/cache/restic`, 8 connections, `RCLONE_BIND=0.0.0.0` |
| Secrets | restic password: `/root/.config/restic/password` (600) and `RESTIC_PASSWORD` in `secrets.env`. FTP login: rclone remote `hostbrr` in `/root/.config/rclone/rclone.conf` (600) and `HOSTBRR_*` in `secrets.env` |
| Status | `/var/lib/rhaus/offsite-backup.json` (live progress every 30 s during a run) and `/var/lib/rhaus/offsite-runs.jsonl` (one line per finished run), served at `http://192.168.4.50:9205/offsite` for the **Offsite backup** tile and the live Server page |
| Log | `/var/log/rhaus-offsite-backup.log` (backup and check) |
| Speed | About 5 to 10 MB/s upload. The first full upload (about 1.3 TB) takes 2 to 3 days. A normal night is mostly the newest guest backups (about 40 to 55 GB) |

If a run is still going when the next one is due (for example the first upload), the new run and the weekly check skip and log it. The tile shows **stale** if there has been no good run for 36 hours.

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `Network is unreachable` | The box's name resolves to IPv6 first and the P50 has no IPv6 route | Keep `RCLONE_BIND=0.0.0.0` in the env file, or add `--bind 0.0.0.0` to rclone by hand |
| `530 Login incorrect` | The FTP password in rclone's config is wrong | Re-enter it (rebuild step 14) |
| `repository is already locked` | A run was killed | Check none is running (`systemctl status rhaus-offsite-backup`), then `restic unlock` |
| Tile says **interrupted** | The run stopped without finishing | Read the log, then `systemctl start rhaus-offsite-backup` |

### Backrest

[Backrest](https://github.com/garethgeorge/backrest) is a web UI for restic: settings, plans, snapshot browser, restores, and a history of every operation with its size and duration. It runs on the P50 host (root, so it can read every folder).

| Setting | Value |
| --- | --- |
| Open | [https://backups.local](https://backups.local/) (Caddy on RHaus to `192.168.4.50:9898`). Homepage tile **Backrest** in the Server group |
| Login | Backrest's own login, kept on because it can delete backups and run commands as root. User `rowan`, password set by Rowan on first visit; save it as `BACKREST_USER` / `BACKREST_PASS` in `secrets.env` |
| Version | 1.14.1, binary `/usr/local/bin/backrest` (pinned; from the GitHub release, checksum checked) |
| Service | `backrest.service` (`host/backrest.service` in this repo). Config `/etc/backrest/config.json` (600), data and logs `/var/lib/backrest` |
| restic | The system restic 0.18.0 (`BACKREST_RESTIC_COMMAND=/usr/bin/restic`). Backrest 1.14.1 asks for 0.19.1 and logs a warning; listing and reading the repo work |
| Repo | `hostbrr` = `rclone:hostbrr:p50-restic`, same password file and rclone settings as the script (`RCLONE_BIND`, 8 connections), idle I/O and low CPU priority |
| Plan `dumps` | `/mnt/storage/backup/offsite-dumps`, keep last 7. A start hook (`/usr/local/sbin/rhaus-offsite-dumps-stage.sh`) waits for vzdump, then hardlinks the newest night of guest backups into that folder (no extra space while the originals exist) |
| Plan `files` | `/mnt/slow/archive`, `/mnt/storage/backup/roon`, `host`, `caddy-ca`, `hdd-archive-records`. Keep 7 daily, 4 weekly, 12 monthly |
| Hooks | After each plan's backup, `/usr/local/sbin/rhaus-offsite-backrest-hook.sh` updates the dashboard tile and the run history |
| Schedules | **Off for now.** The nightly script still runs the backups until the switch-over below |

Backrest tags its snapshots `plan:<id>` and `created-by:p50` and only manages snapshots with those tags. The script's snapshots (tags `files` and `dumps`) get the same tags at the switch-over, so retention and the parent snapshot carry across and nothing is uploaded or rescanned twice.

??? info "Switch-over from the script to Backrest (after the first upload)"
    1. Check the first upload has finished: the Offsite backup tile shows **idle** with a Last good date, and `systemctl is-active rhaus-offsite-backup` says `inactive`.
    2. Stop the script's timers: `systemctl disable --now rhaus-offsite-backup.timer rhaus-offsite-check.timer`.
    3. Give the script's snapshots Backrest's tags, and drop the speed-test snapshots:
       ```
       set -a; . /root/.config/restic/env; set +a
       restic -o rclone.connections=8 tag --tag files --add plan:files,created-by:p50
       restic -o rclone.connections=8 tag --tag dumps --add plan:dumps,created-by:p50
       restic -o rclone.connections=8 forget --tag test
       ```
    4. In Backrest (Repo `hostbrr`, then each plan), set the schedules: plan `dumps` cron `0 3 * * *`, plan `files` cron `30 3 * * *`, repo prune cron `0 6 * * 0` (max unused 10%), repo check cron `0 12 * * 0` (read 25% of the data).
    5. In Backrest, open the repo and press **Index snapshots**, then check both plans list their old snapshots.
    6. The next night, check the Backrest operation list, the Offsite backup tile (Last good) and the run history on the live Server page.

### Managing the offsite backup

All commands run as root on the P50. For `restic` commands, load the settings first: `set -a; . /root/.config/restic/env; set +a`.

| To | Where or how |
| --- | --- |
| See everything, change settings, browse snapshots, restore | Backrest at [backups.local](https://backups.local/) |
| See if it's working | Dashboard, Home tab, **Offsite backup** tile: status, progress, speed and time left during a run, 7-run average speed, box used of 4 TB, last good run |
| See past runs and speeds | [Server (live)](live/server.md#offsite-backup), *Offsite backup runs*: last 30 runs with duration, uploaded, average speed and result (refreshed nightly at 05:30) |
| Read the log | `/var/log/rhaus-offsite-backup.log` (backup and weekly check) |
| Check free space on the box | The tile's **Box used**, or the HostBrr panel (DirectAdmin, `https://ftpus1.hostypanel.com:2222`) |
| Run a backup now | `systemctl start --no-block rhaus-offsite-backup` (skips if one is running) |
| Run the check now | `systemctl start --no-block rhaus-offsite-check` |
| Pause the nightly backup | `systemctl disable --now rhaus-offsite-backup.timer`. Resume with `systemctl enable --now rhaus-offsite-backup.timer` |
| Stop a running backup | `systemctl stop rhaus-offsite-backup`. The next run picks up where it left off; uploaded data is kept |
| Change what's included | Edit `FILES_PATHS` near the top of `/usr/local/sbin/rhaus-offsite-backup.sh` (and the copy in `host/`). Back each folder up from one path only |
| Change retention | The two `forget` lines in the same script (`--keep-daily 7 --keep-weekly 4 --keep-monthly 12` for files, `--keep-last 7` for dumps) |
| Change the schedule | `OnCalendar=` in `/etc/systemd/system/rhaus-offsite-backup.timer` (and `rhaus-offsite-check.timer`), then `systemctl daemon-reload` |
| List snapshots | `restic -o rclone.connections=8 snapshots` |
| Change the FTP password | Re-run the line in rebuild step 14, and update `HOSTBRR_PASS` in `secrets.env` |

## Restore from offsite

Run on the P50 (or any Linux machine with restic, rclone and the `hostbrr` remote set up, see rebuild step 14). Load the settings first:

```
set -a; . /root/.config/restic/env; set +a
restic -o rclone.connections=8 snapshots                  # list snapshots (tags: files, dumps)
restic -o rclone.connections=8 ls latest --tag files /mnt/slow/archive/2019 | head
```

Restore one folder or file to a scratch folder, then copy it into place:

```
restic -o rclone.connections=8 restore latest --tag files --target /mnt/pool/restore --include "/mnt/slow/archive/2019"
```

Restore the newest guest backups, then restore guests from them as usual (`pct restore` / `qmrestore`, or copy them into `/mnt/storage/backup/dump` and use the Proxmox GUI):

```
restic -o rclone.connections=8 restore latest --tag dumps --target /mnt/storage/restore
```

Without the P50: install restic and rclone anywhere, create the `hostbrr` remote (step 14), then use `restic -r rclone:hostbrr:p50-restic` with `RESTIC_PASSWORD` from `secrets.env` or Bitwarden. rclone needs `--bind 0.0.0.0` only where IPv6 doesn't work.

## Where each app keeps its config

Sizes as measured on 2026-11-29.

| Guest | Config | Size |
| --- | --- | --- |
| 100 homeassistant | HA backups (Settings > System > Backups) | 15 MB per backup |
| 102 musicworker | `~/services/slskd`, `~/album-scout` | 6.5 GB + 12 MB |
| 104 sabnzbd | `/root/.sabnzbd` | 4.3 MB |
| 105 prowlarr | `/var/lib/prowlarr` | 6.7 MB |
| 106 radarr | `/var/lib/radarr` | 20 MB |
| 107 sonarr | `/var/lib/sonarr` | 70 MB |
| 112 lidarr | `/var/lib/lidarr` | small |
| 108 jellyfin | `/var/lib/jellyfin`, `/etc/jellyfin` | 302 MB |
| 109 recyclarr | `/root/.config/recyclarr` | 78 MB |
| 110 rhaus | `/opt/rhaus` (git), `/opt/rhaus/secrets.env`, and the HTTPS CA in `/opt/rhaus/caddy/data` (not in git) | small |
| 111 pihole-backup | `/etc/pihole` (a copy of the Pi's settings, refreshed hourly) | small |

## Rebuild the P50 from scratch

If the WD disk is lost too, first get the newest guest backups and host config from the offsite copy ([Restore from offsite](#restore-from-offsite)), then follow these steps.

1. **Install Proxmox VE** on the Micron NVMe. Node name `p50`, IP `192.168.4.50/22`, gateway `192.168.4.1`, DNS `192.168.4.48`, bridge `vmbr0` on `nic0`.
2. **Mount the WD disk.** Add this line to `/etc/fstab`, then run `mkdir -p /mnt/storage && mount -a`:
   ```
   UUID=e0f2c936-fc07-4a3e-a80c-37561345cd1a /mnt/storage ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
   ```
3. **Add the backup storage:**
   ```
   pvesm add dir backup --path /mnt/storage/backup --content backup --is_mountpoint /mnt/storage --prune-backups keep-daily=7,keep-weekly=4,keep-monthly=3
   ```
4. **Read the last host inventory** (`/mnt/storage/backup/host/p50-inventory-<date>.txt`). It lists every guest's config and the disk layout.
5. **Restore host config** from `p50-config-<date>.tar.gz`. Extract to a temp folder and compare rather than overwrite: `/etc/network/interfaces`, apt sources (no-subscription and Tailscale repos), `/etc/fstab`, `/usr/local/sbin`, `/etc/systemd/system`. Don't copy `/etc/pve` back wholesale. Restoring the guests recreates their configs.
6. **Restore the guests** from Datacenter > `backup`, or with `qmrestore` and `pct restore`. Do 100 Home Assistant, 101 Roon and 102 musicworker first, then 103 to 112. Start 111 first if the Pi is also down, so the network has DNS.
7. **Music share.** Roon and musicworker get the music from the P50 over NFS. Reinstall `nfs-kernel-server`, the `/srv/pool-nfs` fstab line and `/etc/exports` (see [Storage pool design](storage-pool.md#music-and-the-nfs-view-2026-11-30)). VM 101 has no USB passthrough any more. The same `/etc/exports` has a second line for `/mnt/storage/backup/roon` (Roon backups), and VM 101's fstab mounts it at `/mnt/music/Roon Database Backups` (see [Music](music.md#roon-backups)).
8. **Reinstall Tailscale** on the host (`tailscale up`) and approve it in the Tailscale admin console.
9. **Check IP reservations** in the eero app. Restored guests keep their MAC addresses, so they get the same IPs back.
10. **Start order.** 111 first. Roon and musicworker mount the music from the P50 over NFS, so they only need the host's pool and NFS server.
11. **Recreate the jobs.** Recreate the backup job with `pvesh create /cluster/backup --id nightly-guests --schedule 02:30 --storage backup --all 1 --mode snapshot --compress zstd --notes-template '{{guestname}}'`. Reinstall the host backup script and timer from `host/` in this repo, then `systemctl enable --now rhaus-host-backup.timer`. Do the same for `rhaus-status.py` and its timer (they feed the dashboard's Status tiles), `rhaus-caddy-ca-backup.sh` and its timer, `pool-transfers.py` and its service (to `/usr/local/bin/`, then `systemctl enable --now pool-transfers`), and the pool mover described in [Storage pool design](storage-pool.md). On the Roon VM (101), if it is rebuilt rather than restored, reinstall `host/roon/roon-nudge.sh` to `/usr/local/sbin/` and its two units, and `roon-nightly-restart.service`/`.timer`, then `systemctl enable --now roon-nudge.timer roon-nightly-restart.timer`. The script also needs `/root/.config/rhaus-backup/pihole.env` (`PIHOLE_APP_PASSWORD`).
12. **Keep the home HTTPS CA.** Restoring LXC 110 from its vzdump brings the CA back with it. If LXC 110 is rebuilt by hand instead, put the `pki` folder back from `/mnt/storage/backup/caddy-ca/` **before Caddy first starts**, or every device must reinstall the certificate. Steps: [HTTPS and the home certificate](https.md#restore-the-ca).
13. **Install restic and rclone:** `apt install -y restic rclone`.
14. **Set up the offsite login.** Rowan enters the FTP password (`HOSTBRR_PASS`) once, in the P50's shell. Paste with Ctrl+Shift+V in the Proxmox web shell; it should say 12 characters, then SAVED:
    ```
    read -rsp 'HostBrr password: ' P; echo; echo "got ${#P} characters"; rclone config create hostbrr ftp host ftpus1.hostypanel.com port 21 user rhausbac explicit_tls true pass "$P" --obscure >/dev/null && echo SAVED; unset P
    ```
    Then put `RESTIC_PASSWORD` into `/root/.config/restic/password` (folder 700, file 600) and copy `host/restic-env.example` to `/root/.config/restic/env` (600). Check with `rclone --bind 0.0.0.0 lsd hostbrr:` and `restic snapshots` (after loading the env file).
15. **Reinstall Backrest.** Install the v1.14.1 binary to `/usr/local/bin/backrest`, copy `host/backrest.service` to `/etc/systemd/system/`, `host/rhaus-offsite-dumps-stage.sh` and `host/rhaus-offsite-backrest-hook.sh` to `/usr/local/sbin/`, and `host/backrest-config.json` to `/etc/backrest/config.json` (600). Then `systemctl enable --now backrest`, open [backups.local](https://backups.local/) and create the `rowan` user. After the switch-over, set the schedules as in step 4 of the switch-over.
16. **Reinstall the offsite jobs.** Copy `rhaus-offsite-backup.sh`, `rhaus-offsite-check.sh` and `rhaus-offsite-status.py` from `host/` to `/usr/local/sbin/` (mode 755), and the four `rhaus-offsite-*` units to `/etc/systemd/system/`. Then `systemctl daemon-reload && systemctl enable --now rhaus-offsite-backup.timer rhaus-offsite-check.timer`. The repo already exists on the box; don't run `restic init` again.
17. **Verify.** Open the dashboard at `https://rhaus.local` (or `http://192.168.4.42`) and check the padlock, then run the refresh so the live pages update. Check the Offsite backup tile after the next 03:00 run.

## Restore one guest

Open the guest in Proxmox, go to Backup, and pick Restore. That replaces the guest's disk. To test without touching the original, restore to a spare ID and keep it powered off, or start it with networking disabled.

To move Home Assistant to new hardware, use an HA backup instead. Install HA, choose "Restore from backup", and enter `HA_BACKUP_KEY`.

## Restore the home HTTPS CA

See [HTTPS and the home certificate](https.md#restore-the-ca). The key point: restore the `pki` folder before Caddy starts.

## Restore Pi-hole

In Pi-hole, go to Settings > Teleporter and import the latest `pihole-teleporter-<date>.zip`.

The backup Pi-hole (LXC 111) is in the nightly guest backup. Restoring it is rarely worth it: a fresh Debian container with Pi-hole installed gets all its settings back at the next hourly sync. See [Updating the Pi-hole safely](pihole-update.md).

## Test the backups

- Once a quarter, restore one LXC to a spare ID with its network off. Check that it boots and the app's data is there, then delete it.
- Once a quarter, restore a few archive files from the offsite copy and compare them with the originals (`sha256sum`).

??? abstract "History"

    | Date | Change |
    | --- | --- |
    | 2026-12-07 | Offsite copy to a HostBrr storage box with restic (archive, Roon backups, host config, CA, records, newest guest backups). Weekly check. Offsite backup tile. Backblaze Computer Backup on RD-G16 |
    | 2026-12-02 | Roon backups moved to their own NFS share |
    | 2026-11-28 | Local backups set up: vzdump job, host config, Pi-hole, Home CA |

# Open questions

- [x] Backups set up 2026-11-28 (local, on the WD disk). See [Backups and rebuild](backup-rebuild.md).
- [ ] Offsite copy: Backblaze B2 (Rowan to set up the account).
- [x] Pi-hole Teleporter export works (app_sudo turned on 2026-11-28).
- [ ] Encrypted backup of the secrets folder (waiting on a password manager).
- [x] Roon music is on the LaCie USB drive in VM 101. Replaceable, so not backed up (Rowan, 2026-11-28).
- [ ] Is musicworker's slskd meant to start on boot (and should its compose wait for the Roon mount)?
- [ ] What are .23/.35 ("SHIP 2.0"), .28 (:8000) and .43 (lighttpd)?
- [ ] Does anything besides media go on the WD `server-data` disk?
- [ ] Add a Pi-hole local DNS name like `rhaus.lan` for the dashboard?
- [ ] Off-site copy of the photo archive.
- [x] Settled 2026-11-28: the KB lives here (Markdown in git, served by the dashboard), not in the Claude Doc.
- [x] Settled: eero router, guest IPs reserved in the eero app.
- [x] Settled: slskd runs in Docker on musicworker, port 5030.
- [ ] Storage pool decisions (see [Storage pool design](storage-pool.md#decisions-for-rowan)): internal 2.5-inch bay for the SATA SSD, a third archive copy on the P50, size of the new large drive.
- [ ] SABnzbd `usenet/incomplete` holds 240 GB of probably stuck jobs (2026-11-28).
- [ ] LaCie drive size (it's passed through to the Roon VM, so the host can't see it).

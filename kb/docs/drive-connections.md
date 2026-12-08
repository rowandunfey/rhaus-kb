# Drive connections plan (P50)

Every port and slot on the P50, what feeds it, what each pool drive really reads at, and a plan for faster connections. This is a plan: nothing here has been changed yet.
{ .kb-lead }

!!! warning "What limits the pool today"
    - **Most hard drives are slow on their own.** The WD 4 TB reads at 68 MB/s and the LaCie at 116 MB/s. No port change makes them faster.
    - **mergerfs does not stripe.** One file is read from one drive, so a file's speed is that drive's speed.
    - **The hub on the USB-C port was the one real port bottleneck.** Fixed 2026-12-08 by moving the LaCie to a USB-A port: AKIRA now keeps 440 MB/s with both busy.
    - **Clients get at most about 280 MB/s** over the 2.5 GbE link. New files on the NVMe (2.4 GB/s) already fill it. Faster connections mostly help the mover, SnapRAID, and several jobs running at once.

## Where everything connects

All the storage and USB hangs off the CM236 chipset (PCH). The chipset reaches the CPU over one DMI 3.0 link, about 3.9 GB/s, shared by all of it. Only the Quadro graphics card uses the CPU's own PCIe lanes. Read on the host 2026-12-08 (`lspci -tv`, `lsusb -t`).

| Port or slot | Fed by | Link | Real ceiling | In use now |
| --- | --- | --- | --- | --- |
| M.2 slot 1 | PCH root port #17 (`00:1b.0`) | PCIe 3.0 x4 | About 3.5 GB/s | Micron 2450 NVMe (Proxmox, guests), reads 2.5 GB/s |
| M.2 slot 2 | PCH root port #9 (`00:1d.0`) | PCIe 3.0 x4 | About 3.5 GB/s | Samsung 950 PRO NVMe (`scratch`, first pool branch), reads 2.4 GB/s |
| 2.5-inch bay (7 mm) | PCH SATA (`00:17.0`, AHCI) | SATA 6 Gb/s | About 550 MB/s | Empty. Needs the P50 caddy and cable. The kernel reports "0/2 ports implemented" now, likely because the bay was empty at boot: confirm the port appears once a drive is fitted |
| USB-A ports (4, one always-on) | PCH USB 3.0 controller (`00:14.0`), bus 2 | 5 Gbps **per port** | About 450 MB/s per port | WD 4 TB, 2.5G network adapter, WD 20 TB (`disk3`), LaCie (`slow2`, moved here 2026-12-08). All four in use |
| USB-C / Thunderbolt 3 | Alpine Ridge DSL6340 (2-port chip, one port wired) on PCH root port #5 (`00:1c.4`) | PCIe 3.0 x4 to the chip | Thunderbolt: about 2.7 GB/s. USB mode: 10 Gbps, about 1 GB/s | Powered hub (5 Gbps uplink): AKIRA (`fast3`) only |
| ExpressCard/34 (if fitted) | PCH root port #1 (`00:1c.0`, empty hot-plug x1) plus USB 2.0 | PCIe x1 | About 200 to 400 MB/s, depending on the card | Empty. Rowan confirmed the slot is there (2026-12-08), even though the firmware's slot list doesn't show it |
| SD card reader | Realtek RTS525A on PCH root port #13 | PCIe x1 | Card speed | Empty |
| Docking connector (underside) | PCH USB and display | USB 3.0 through the dock's hub | One 5 Gbps uplink | No dock |
| Quadro M2000M | CPU PCIe x16 | PCIe 3.0 x16 | Not usable for storage | Idle (Proxmox host) |

??? info "Details from the host check"
    - **USB-A ports each get their own 5 Gbps.** The KB used to say they share one 5 Gbps bus. They are separate root ports on one controller inside the chipset. Measured: the 20 TB read 239 MB/s alone and 239 MB/s with the WD 4 TB reading at the same time.
    - **The Thunderbolt chip** shows only its USB controller (`3d:00.0`). There is no Thunderbolt NHI and the `thunderbolt` module isn't loaded, because nothing Thunderbolt is plugged in. Its PCIe link idles at 2.5 GT/s x4 (about 1 GB/s), which also caps everything in USB mode. A Thunderbolt device brings it up to 8 GT/s x4.
    - **20 TB and WD 4 TB use the older `usb-storage` driver**, not UAS. Their enclosures don't offer UAS. The hub's two drives use UAS.
    - **AKIRA's enclosure** is a Sabrent with a JMicron JMS561U bridge. Its drive counts as "rotational" over USB, which is wrong (it's an SSD).
    - **PCIe errors:** "xhci_hcd 0000:3d:00.0: AER: can't recover" twice on 2026-11-30, each time the hub was plugged in. None since.
    - **ExpressCard:** Lenovo's datasheet lists "1 x ExpressCard/34" and an optional smart card reader. The empty PCIe x1 hot-plug root port `00:1c.0` is the kind of lane an ExpressCard slot uses, but `dmidecode` lists only SmartCard, Media Card and SIM slots, and the smart card reader is fitted. Rowan confirmed the slot is on the machine.
    - **SATA:** the AHCI controller logs "0/2 ports implemented". Firmware may only enable the bay's port when a drive is present at boot.
    - Host: P50 20ENCTO1WW, BIOS 1.75 (2024-03-18), i7-6820HQ.

## Measured read speeds

Raw reads with `dd`, 2 GB, direct I/O, no writes (2026-12-08).

| Drive | Branch | Connection | Alone | With its port neighbour | All four USB drives at once |
| --- | --- | --- | --- | --- | --- |
| Samsung 950 PRO NVMe | `scratch` | Internal M.2 | 2.4 GB/s | | |
| Micron 2450 NVMe | (Proxmox) | Internal M.2 | 2.5 GB/s | | |
| AKIRA, 850 EVO SSD | `fast3` | Hub on USB-C | 441 MB/s | 230 MB/s (with LaCie) | 228 MB/s |
| WD Elements 20 TB | `disk3` | USB-A | 239 MB/s | 239 MB/s (with WD 4 TB) | 238 MB/s |
| LaCie, Seagate 2 TB | `slow2` | Hub on USB-C | 116 MB/s | 115 MB/s | 115 MB/s |
| WD My Passport 4 TB (SMR) | WD | USB-A | 68 MB/s | 67 MB/s | 82 MB/s |

## The plan

Known since 2026-12-08: the Brydge dock is a Thunderbolt Stone Pro, the ExpressCard/34 slot is there, and Rowan has the 2.5-inch caddy and cable.


Hard drives go on the USB-C / Thunderbolt port in one enclosure. SSDs stay on the chipset: NVMe, the SATA bay and a USB-A port. That gives the slow drives and the fast drives separate paths without a second Thunderbolt port.

| Step | What | Cost | Gain |
| --- | --- | --- | --- |
| 1 | **Done 2026-12-08.** Move the LaCie off the hub to the free USB-A port. Measured after: LaCie 132 MB/s and AKIRA 440 MB/s at the same time | $0 | AKIRA gets the hub's 5 Gbps to itself (441 MB/s again); the LaCie keeps its 116 MB/s |
| 2 | Take AKIRA out of its Sabrent enclosure and fit it in the 2.5-inch bay. It keeps its data and UUID, so `fast3` mounts as before. This replaces the old plan to put the ex-Windows SSD there | About $27 for caddy and cable | About 550 MB/s native SATA, real TRIM and SMART, one less USB device, and the USB-C port is free for the enclosure |
| 3 | Buy a 4-bay enclosure for the USB-C / Thunderbolt port. Shuck the 20 TB into it. Add the second 20 TB (parity) when bought | $150 to $400, see below | Hard drives are fine one per USB-A port, but after step 1 all four ports are taken. The enclosure gives room for parity and more drives, and gets the 20 TB off its `usb-storage` enclosure |
| 4 | Move the powered hub to a USB-A port, or onto the Brydge dock (portable drives only) | $0 | Keeps the hub without blocking the Thunderbolt port |
| 5 | Move the pool data off the WD 4 TB onto the 20 TB, then keep the WD for backups only | $0 | The 68 MB/s drive stops serving media. Needs Rowan's OK when it's time |
| 6 | Put the LaCie's 2 TB drive in the enclosure's spare bay, or retire it | $0 | Optional. It's a small, slow drive |

### Which enclosure

Put the enclosure on the USB-C port (about 1 GB/s), not a USB-A port. On 5 Gbps USB-A (about 440 MB/s shared) day-to-day use is the same, but SnapRAID sync and scrub, which read every drive at once, take about twice as long. Hardware RAID in the enclosure is not worth it: clients are capped near 280 MB/s by 2.5 GbE, and RAID would hide SMART, need same-size drives, and tie the data to the enclosure model.


| Option | Connection | Price | Good | Watch out |
| --- | --- | --- | --- | --- |
| **TerraMaster D4-320** (recommended) | USB 10 Gbps | [$219.99 Newegg](https://www.newegg.com/p/0VN-00AD-00032), often [$152 to $171 on sale](https://slickdeals.net/f/18674011-terramaster-d4-320-external-hard-drive-enclosure-4bay-usb-3-2-gen2-10gbps-type-c-usb-storage-hot-swappable-plug-and-play-diskless-151-99) | Cheapest. No Thunderbolt setup on Linux. About 1 GB/s across 4 drives, which 4 hard drives at 240 MB/s just fit | All four drives sit behind one USB bridge: a USB reset drops all four at once (mergerfs keeps running, the branches vanish until remount) |
| TerraMaster D4-321 (new model) | USB 10 Gbps | [$199.99](https://www.techpowerup.com/355026/terramaster-introduces-d4-321-4-bay-das-with-10gbps-usb-connectivity-and-up-to-128tb-capacity?type=Homelab) | Same idea, newer | Few reviews yet |
| TerraMaster D4 Thunderbolt 3 | Thunderbolt 3, 2 ports (daisy chain) | [$399.99 Newegg](https://www.newegg.com/terramaster-d4-thunderbolt-3-enclosure/p/14G-00NB-00001) | Drives show up as real SATA disks: full SMART, no USB quirks. Second port can chain the Brydge dock | Twice the price. Needs Thunderbolt authorised on Proxmox (`bolt`) before the pool mounts at boot |
| OWC ThunderBay 4 | Thunderbolt 3 or 4, 2 ports | [About $400 diskless](https://cloudzat.com/owc-thunderbay-4/) | Same as above, well known on Linux. Two ASMedia ASM1062 SATA chips, so each pair of drives shares about 400 MB/s | Same as above |
| DIY: Thunderbolt NVMe enclosure + M.2 6-port SATA card | Thunderbolt 3 | [Acasis TBU405 Air $79](https://www.newegg.com/acasis-tbu405air-enclosure/p/0VN-006R-00056) + ASM1166 M.2 card about $35 + power supply and drive cage | Six native SATA ports for about $150 to $200 in total | Tinkering: SATA power, cables, cooling. ASM1166 cards need current firmware for power saving on Linux |
| TerraMaster D2-320 (2-bay) | USB 10 Gbps | [$118.99 Newegg](https://www.newegg.com/terramaster-d2-320-hdd-ssd-222-x-119-x-154-mm/p/0VN-00AD-00028) | Cheap if it stays at two 20 TB drives | No room to grow |

The 2.5-inch bay caddy and cable: [P50/P51 kit, $26.79 + shipping](https://www.ebay.com/itm/166321578150) (check that the cable is the right side for the bay). A second WD Elements 20 TB for parity is about [$700 today](https://datacenterdisk.com/external-drives/wd-elements); it was [$549.99 over Black Friday](https://www.howtogeek.com/wds-20tb-elements-desktop-drive-is-54999-right-now/). Prices checked 2026-12-08.

### Creative uses of the ports

| Idea | How | Verdict |
| --- | --- | --- |
| Chain the Brydge dock behind a Thunderbolt enclosure | P50 → Thunderbolt enclosure → Brydge dock. The dock brings its own USB controller (a 10 Gbps USB-C port and USB-A ports), separate from the P50's | Works only with a Thunderbolt enclosure and a Thunderbolt Brydge (Stone Pro TB3 or TB4). Gives a fourth separate path for SSDs or the hub. Everything on one cable: unplug it and all of it drops |
| Brydge dock alone on the USB-C port | P50 → Brydge dock → USB 10 Gbps enclosure on the dock's USB-C port, hub on its USB-A | Cheap way to put the Thunderbolt link (2.7 GB/s) in front of a USB enclosure. The dock's USB controller sets the real ceiling: test before relying on it |
| ExpressCard USB 3.0 card | A 1- or 2-port ExpressCard/34 USB 3.0 card (NEC/Renesas chip) | A separate USB controller, about 300 to 400 MB/s. New cards are mostly gone ([SIIG](https://www.bestbuy.com/site/siig-2-port-expresscard-34-host-adapter-with-2-superspeed-usb-3-0-ports/5319558.p) discontinued); used ones cost about $10 to $25. Low priority: the USB-A ports already have their own 5 Gbps each |
| ExpressCard eSATA card | eSATA at 3 Gb/s | Not worth it: one drive, old standard |
| Docking connector | ThinkPad Workstation Dock | Its USB ports share one hub. Not worth it for storage |
| Faster network | Thunderbolt 10GbE adapter on the USB-C port | The only way past 280 MB/s for clients, but the switch is 2.5G, so it needs a 10G switch port too. Not now |

### Questions for Rowan

| Question | Why it matters |
| --- | --- |
| Exact Brydge model (Stone Pro TB3 or Stone Pro TB4)? | Rowan thinks it's the Stone Pro, and it's Thunderbolt, so it can chain behind a Thunderbolt enclosure. Either works on the P50 |
| USB 10 Gbps or Thunderbolt enclosure? | $150 to $220 vs about $400. Recommendation: the D4-320, unless the Brydge is Thunderbolt and you want the chain |
| Buy the second 20 TB for parity now or later? | Prices are up about $150 since Black Friday |

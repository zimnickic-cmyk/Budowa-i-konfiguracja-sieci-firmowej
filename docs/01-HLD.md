[🇬🇧 English](../03-firewall-acl.md) | [🇵🇱 Polski](03-firewall-acl.md)

# HLD — Small Business Network Architecture

## 1. Project Objective

Design, deploy, and validate a secure, scalable corporate network for a small office environment comprising:

* 10 desktop workstations (`Windows 11 Pro`, domain-joined),
* 2 PoE+ Wi-Fi 6 access points (ground floor & first floor),
* 2 networked printing devices (isolated subnet),
* 1 central rack housing the edge router, core PoE+ switch, primary server (AD DS/DNS/File), and backup NAS.

## 2. Core Components

| Layer | Device / Platform | Role |
| :--- | :--- | :--- |
| Edge Router / Firewall | MikroTik RB4011iGS (`RTR-GW-01`) | Default gateway for routed VLANs, NAT, inter-VLAN firewall, DHCP, CAPsMAN |
| Core L2/L3 PoE+ Switch | MikroTik CRS328-24P-4S+RM (`SW-CORE-01`) | 802.1Q segmentation, PoE+ delivery, L2 backup isolation, 10G SFP+ aggregation |
| Wireless Access Points | 2x MikroTik cAP ax (`AP-PARTER-01`, `AP-PIETRO-02`) | Wi-Fi 6 access with `802.11r/k/v` fast roaming managed via CAPsMAN |
| Primary Server | Dell PowerEdge R730 (`SRV-DC-01`) | Active Directory Domain Services (AD DS), internal DNS, file shares, iDRAC OOB |
| Backup Storage | QNAP TS-464eU-8G (`NAS-BCK-01`) | Dedicated backup target (`VLAN 50`) and management interface (`VLAN 99`) |

## 3. Core Architectural Mechanisms

1. **IEEE 802.1Q VLAN Segmentation:** Strict separation of employees, guests, servers, printers, backup traffic, management plane, and unused switch ports.
2. **Dedicated L2-Only Backup Network (`VLAN 50`):** Direct Layer 2 isolation between `Dell PowerEdge R730 (NIC 2)` and `QNAP TS-464eU-8G (Port 1)` on `SW-CORE-01` with **no default gateway** and **not carried across the router trunk** to minimize ransomware blast radius.
3. **Switch Port Hardening (`VLAN 999` — Parking):** All unused ports are assigned to `VLAN 999` (no L3 routing) and administratively disabled (`disabled=yes`). `PVID 999` is enforced as the Native VLAN on the 10 Gbps core trunk.
4. **10 Gbps Backbone (SFP+):** DAC link connecting `RTR-GW-01` (`RB4011iGS`) to `SW-CORE-01` (`CRS328-24P-4S+RM`) for high-throughput inter-VLAN routing.
5. **Centralized Wireless (CAPsMAN):** Managed from `RTR-GW-01`, controlling both `cAP ax` APs with `802.11r/k/v` fast roaming.
6. **Centralized Identity (Active Directory):** `SRV-DC-01` delivers AD DS, internal DNS, file shares, and GPO enforcement, supported by automated PowerShell provisioning (`scripts/Import_usersAD.ps1`).

## 4. Security Zones (VLAN Overview)

* **VLAN 10 — `PRACOWNICY` (`192.168.10.0/24`):** Corporate LAN workstations (10x PC) and corporate Wi-Fi.
* **VLAN 20 — `GOSCIE` (`192.168.20.0/24`):** Isolated guest Wi-Fi (WAN egress only; public DNS `1.1.1.1`, `8.8.8.8`).
* **VLAN 30 — `SERWERY` (`192.168.30.0/24`):** Production AD DS, DNS, and file shares.
* **VLAN 40 — `DRUKARKI` (`192.168.40.0/24`):** Network printers and MFPs.
* **VLAN 50 — `BACKUP` (`192.168.50.0/24`):** L2-isolated backup traffic (`NIC 2` ↔ `QNAP Port 1`, no routing/gateway).
* **VLAN 99 — `MANAGEMENT` (`192.168.99.0/24`):** Network infrastructure, `iDRAC`, and `NAS` management interfaces.
* **VLAN 999 — `PARKING` (Blackhole):** Unused ports and trunk Native VLAN (`PVID`).

## 5. High-Level Traffic Flow Policy

* Default inter-VLAN policy: **DENY ALL** (explicit drop rule at the bottom of the `forward` chain).
* `VLAN 10` → AD/DNS/SMB on `VLAN 30`; printing ports on `VLAN 40`; Internet (WAN).
* `VLAN 20` → Internet (WAN) only; zero access to RFC1918 internal subnets.
* `VLAN 50` → strictly intra-VLAN L2 only (`192.168.50.10` ↔ `192.168.50.20`).
* `VLAN 99` → restricted administrative access only (local service ports `ether10` on router / `ether22` on switch).

## 6. Related Documentation

* [02-LLD.md](02-LLD.md) — IPAM plan, hardware inventory, and physical port mappings.
* [03-firewall-acl.md](03-firewall-acl.md) — MikroTik inter-VLAN firewall matrix.
* [04-verification-checklist.md](04-verification-checklist.md) — L2/L3, Wi-Fi, AD, and negative isolation tests.

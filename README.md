[🇬🇧 English](README.md) | [🇵🇱 Polski](README.pl.md)

# Enterprise Network Lab — MikroTik VLANs, Wi-Fi 6 & Active Directory

Architecture documentation, sanitized RouterOS exports, and automation scripts for a segmented small-business network built around **MikroTik (RB4011iGS, CRS328-24P-4S+RM, cAP ax)**, **Dell PowerEdge R730 (Active Directory / DNS)**, and **QNAP TS-464eU-8G (Backup NAS)**[cite: 3].

> **Anonymization Notice:** Hostnames, RFC1918 subnets, and configuration exports are intended for documentation and portfolio purposes. Remove secrets, Wi-Fi PSKs, VPN/WireGuard keys, certificates, and public IP addresses before committing changes.

## Executive Summary (For Recruiters & Tech Leads)
- **Scope:** Designed, configured, and documented a segmented corporate network for 10 Windows 11 Pro workstations, 2 PoE+ Wi-Fi 6 access points, 2 network printers, Active Directory / DNS services, and isolated backup storage[cite: 3].
- **Key Architectural Decisions:**
  - **10 Gbps SFP+ Backbone:** `RTR-GW-01` (`RB4011iGS`) ↔ `SW-CORE-01` (`CRS328-24P-4S+RM`) for high-throughput inter-VLAN routing.
  - **L2-Isolated Backup Zone (`VLAN 50`):** Dedicated `Dell NIC2` ↔ `QNAP Port 1` link on the core switch with no default gateway and no trunking across the router.
  - **Switch Port Hardening (`VLAN 999` — Parking):** Unused ports are administratively disabled and assigned to a blackhole VLAN; `PVID 999` is enforced as the Native VLAN on trunks.
  - **Centralized Wi-Fi (CAPsMAN):** Dual `cAP ax` APs (`AP-PARTER-01`, `AP-PIETRO-02`) with `802.11r/k/v` fast roaming across corporate (`VLAN 10`) and guest (`VLAN 20`) SSIDs[cite: 3].
  - **Identity & Automation:** Active Directory / DNS on `SRV-DC-01` paired with a PowerShell user provisioning script (`Import_usersAD.ps1`)[cite: 3].

## Topology (HLD)

![Enterprise network topology diagram](diagrams/network-topology.png)

*Editable source:* [`diagrams/network-topology.drawio`](diagrams/network-topology.drawio)

## Tech Stack
| Layer | Device / Platform | Role |
| :--- | :--- | :--- |
| Edge Router | MikroTik RB4011iGS (`RTR-GW-01`) | Inter-VLAN routing, firewall, DHCP, CAPsMAN |
| Core Switch | MikroTik CRS328-24P-4S+RM (`SW-CORE-01`) | 802.1Q segmentation, PoE+, L2 backup isolation |
| Wireless | MikroTik cAP ax (`AP-PARTER-01`, `AP-PIETRO-02`) | Wi-Fi 6 access points (ground floor & first floor) |
| Server / Identity | Dell PowerEdge R730 (`SRV-DC-01`) | AD DS, DNS, file shares, iDRAC OOB |
| Backup Storage | QNAP TS-464eU-8G (`NAS-BCK-01`) | Dedicated backup target (`VLAN 50`) & mgmt (`VLAN 99`) |
| Automation | PowerShell (`Import_usersAD.ps1`) | Bulk Active Directory user provisioning |

## VLAN & IPAM Overview
| VLAN ID | Name | Subnet | Gateway | DHCP | Purpose |
| :---: | :--- | :--- | :--- | :---: | :--- |
| `10` | `PRACOWNICY` | `192.168.10.0/24` | `192.168.10.1` | `.100–.200` | Corporate workstations (10x) & corporate Wi-Fi |
| `20` | `GOSCIE` | `192.168.20.0/24` | `192.168.20.1` | `.50–.250` | Isolated guest Wi-Fi (Internet only) |
| `30` | `SERWERY` | `192.168.30.0/24` | `192.168.30.1` | Disabled | AD DS, DNS (`192.168.30.10`), file shares |
| `40` | `DRUKARKI` | `192.168.40.0/24` | `192.168.40.1` | Disabled | Network printers (`LEX9150`, `LEX9151`) |
| `50` | `BACKUP` | `192.168.50.0/24` | None (L2 only) | Disabled | Dedicated backup link (`Dell NIC2` ↔ `QNAP Port 1`) |
| `99` | `MANAGEMENT` | `192.168.99.0/24` | `192.168.99.1` | Disabled | Network mgmt, iDRAC, NAS mgmt |
| `999` | `PARKING` | Blackhole | None | Disabled | Unused ports & trunk Native VLAN (`PVID`) |

## Documentation Index
- [01-HLD.md](docs/01-HLD.md) — objectives, security zones, traffic assumptions, and architecture notes.
- [02-LLD.md](docs/02-LLD.md) — full IPAM, hardware inventory, and physical port mappings.
- [03-firewall-acl.md](docs/03-firewall-acl.md) — MikroTik inter-VLAN firewall matrix and AD/DNS rules.
- [04-verification-checklist.md](docs/04-verification-checklist.md) — L2/L3, Wi-Fi, AD, and negative isolation test plan.

## Repository Layout
```text
├── README.md                             # Version EN (default)
├── README.pl.md                          # Wersja PL
├── docs/
│   ├── 01-HLD.md                         # High-level architecture, zones & traffic assumptions
│   ├── 02-LLD.md                         # IPAM, inventory & physical port mappings
│   ├── 03-firewall-acl.md                # Inter-VLAN firewall matrix & AD/DNS rules
│   └── 04-verification-checklist.md      # L2/L3, Wi-Fi, AD & negative isolation tests
│   └── pl/
│       ├── 01-HLD.md                     # PL — Architektura wysokopoziomowa
│       ├── 02-LLD.md                     # PL — Projekt szczegółowy (IPAM i porty)
│       ├── 03-firewall-acl.md            # PL — Macierz reguł firewalla
│       └── 04-verification-checklist.md  # PL — Checklista weryfikacyjna
├── diagrams/
│   ├── network-topology.drawio
│   └── network-topology.png
├── configs/
│   ├── RTR-GW-01.rsc
│   ├── SW-CORE-01.rsc
│   ├── AP-PARTER-01.rsc
│   └── AP-PIETRO-02.rsc
└── scripts/
    └── Import_usersAD.ps1
```
## Security & Operational Hygiene
- Explicit default-deny inter-VLAN forwarding with VLAN 50 excluded from the router trunk.
- Dedicated VLAN 99 management plane with local service ports (ether10 on RTR-GW-01, ether22 on SW-CORE-01).
- Pre-commit sanitization review for RouterOS .rsc exports and PowerShell scripts.

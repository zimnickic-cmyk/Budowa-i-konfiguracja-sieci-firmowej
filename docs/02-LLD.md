[🇬🇧 English](02-LLD.md) | [🇵🇱 Polski](docs/pl/02-LLD.md)

# LLD — Low-Level Design (Small Business Network)

## 1. VLAN & IP Addressing Plan (IPAM)

| VLAN ID | Name | Subnet / Mask | Gateway | DHCP Range | DNS (DHCP) | Purpose & Policy |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| `10` | `PRACOWNICY` | `192.168.10.0/24` | `192.168.10.1` | `.100–.200` | `192.168.30.10` | Corporate PCs (10x) & corporate Wi-Fi |
| `20` | `GOSCIE` | `192.168.20.0/24` | `192.168.20.1` | `.50–.250` | `1.1.1.1, 8.8.8.8` | Isolated guest Wi-Fi (Internet only) |
| `30` | `SERWERY` | `192.168.30.0/24` | `192.168.30.1` | Disabled | `192.168.30.10` | AD DS/DNS & file shares |
| `40` | `DRUKARKI` | `192.168.40.0/24` | `192.168.40.1` | Disabled | `192.168.30.10` | Network printers & MFP |
| `50` | `BACKUP` | `192.168.50.0/24` | None (L2 only) | Disabled | None | Backup link (`Dell NIC2` ↔ `QNAP Port 1`) |
| `99` | `MANAGEMENT` | `192.168.99.0/24` | `192.168.99.1` | Disabled | `192.168.30.10` | Mgmt UIs, iDRAC, NAS mgmt |
| `999` | `PARKING` | None (Blackhole) | None | Disabled | None | Unused ports & trunk Native VLAN |

## 2. Infrastructure Inventory

| Hostname | Model | Role | Location | VLAN | IP Address |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `RTR-GW-01` | MikroTik RB4011iGS | Edge Router, Firewall, DHCP, CAPsMAN | Rack | `99` | `192.168.99.1` (+ `.1` GW on 10, 20, 30, 40) |
| `SW-CORE-01` | MikroTik CRS328-24P-4S+RM | Core L2/L3 PoE+ Switch | Rack | `99` | `192.168.99.2` |
| `AP-PARTER-01` | MikroTik cAP ax (`cAPGi-5HaxD2HaxD`) | Wi-Fi 6 AP (PoE+) | Ground Floor | `99` | `192.168.99.3` (broadcasts VLAN 10, 20) |
| `AP-PIETRO-02` | MikroTik cAP ax (`cAPGi-5HaxD2HaxD`) | Wi-Fi 6 AP (PoE+) | First Floor | `99` | `192.168.99.4` (broadcasts VLAN 10, 20) |
| `SRV-DC-01` | Dell PowerEdge R730 (`NIC 1`) | Primary Server: AD DS, DNS, Files | Rack | `30` | `192.168.30.10` |
| `SRV-DC-01-BCK` | Dell PowerEdge R730 (`NIC 2`) | Dedicated Backup Interface | Rack | `50` | `192.168.50.10/24` (no GW) |
| `SRV-DC-01-IDRAC` | Dell iDRAC (OOB) | Remote Hardware Management | Rack | `99` | `192.168.99.5` |
| `NAS-BCK-01` | QNAP TS-464eU-8G (`Port 1`) | Backup Storage (SMB/NFS/iSCSI) | Rack | `50` | `192.168.50.20/24` (no GW) |
| `NAS-BCK-01-MGMT` | QNAP TS-464eU-8G (`Port 2`) | NAS Admin Interface | Rack | `99` | `192.168.99.6` |

## 3. Endpoints & Peripherals

| Hostname | Model | OS / Type | Location | VLAN | IP Address |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `DES9801`–`DES9810` | Lenovo ThinkCentre neo 50t (10x) | Windows 11 Pro | Office | `10` | DHCP (`192.168.10.100–200`) |
| `LEX9150` | Lexmark MS521 | Network Laser Printer | Office | `40` | `192.168.40.10` (static) |
| `LEX9151` | Lexmark CX922de | Network MFP | Office | `40` | `192.168.40.11` (static) |

## 4. Physical Port Mapping

### 4.1. `RTR-GW-01` (MikroTik RB4011iGS)

| Port | Mode | PVID | Tagged VLANs | Connected Device | Notes |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `ether1` | WAN | — | — | ISP Modem / Router | Internet egress (DHCP/Static + NAT) |
| `sfp-sfpplus1` | Trunk | `999` | `10, 20, 30, 40, 99` | `SW-CORE-01` (`sfp-sfpplus1`) | 10 Gbps DAC backbone (no `VLAN 50`) |
| `ether2`–`ether9` | Access | `999` | — | Unused (Parking) | `disabled=yes` |
| `ether10` | Access | `99` | — | Local Admin Service Port | Emergency management access |

### 4.2. `SW-CORE-01` (MikroTik CRS328-24P-4S+RM)

| Port(s) | Mode | PVID | Tagged VLANs | PoE | Connected Device | Notes |
| :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| `sfp-sfpplus1` | Trunk | `999` | `10, 20, 30, 40, 99` | No | `RTR-GW-01` (`sfp-sfpplus1`) | 10 Gbps uplink (`VLAN 999` Native) |
| `sfp-sfpplus2`–`4` | Access | `999` | — | No | Unused (Parking) | `disabled=yes` |
| `ether1`–`ether10` | Access | `10` | — | Off | `DES9801`–`DES9810` | Corporate workstations |
| `ether11`–`ether12` | Access | `40` | — | Off | `LEX9150`, `LEX9151` | Network printers |
| `ether13` | Access | `30` | — | Off | `SRV-DC-01` (`NIC 1`) | Production AD/DNS/File |
| `ether14` | Access | `50` | — | Off | `SRV-DC-01-BCK` (`NIC 2`) | Backup interface (L2 only) |
| `ether15` | Access | `99` | — | Off | `SRV-DC-01-IDRAC` | Dell iDRAC OOB |
| `ether16` | Access | `50` | — | Off | `NAS-BCK-01` (`Port 1`) | QNAP backup target (L2 only) |
| `ether17` | Access | `99` | — | Off | `NAS-BCK-01-MGMT` (`Port 2`) | QNAP admin UI |
| `ether18`–`ether21` | Access | `999` | — | Off | Unused (Parking) | `disabled=yes` |
| `ether22` | Access | `99` | — | Off | Local Admin Service Port | Emergency laptop access |
| `ether23` | Trunk | `99` | `10, 20` | Auto-On (PoE+) | `AP-PARTER-01` (`cAP ax`) | Mgmt (`PVID 99`) + Wi-Fi (`10, 20`) |
| `ether24` | Trunk | `99` | `10, 20` | Auto-On (PoE+) | `AP-PIETRO-02` (`cAP ax`) | Mgmt (`PVID 99`) + Wi-Fi (`10, 20`) |

## 5. Related Documentation

* [01-HLD.md](01-HLD.md) — High-Level Design and architectural goals.
* [03-firewall-acl.md](03-firewall-acl.md) — MikroTik inter-VLAN firewall matrix.
* [04-verification-checklist.md](04-verification-checklist.md) — L2/L3, Wi-Fi, AD, and negative isolation tests.

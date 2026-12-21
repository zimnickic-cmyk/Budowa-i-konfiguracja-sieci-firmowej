[🇬🇧 English](../02-LLD.md) | [🇵🇱 Polski](02-LLD.md)

# LLD — Projekt szczegółowy sieci firmowej (Low-Level Design)

## 1. Plan adresacji IP i VLAN (IPAM)

| ID VLAN | Nazwa sieci | Podsieć / Maska | Brama domyślna | Zakres DHCP | DNS (DHCP) | Przeznaczenie i polityka |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| `10` | `PRACOWNICY` | `192.168.10.0/24` | `192.168.10.1` | `.100–.200` | `192.168.30.10` | Stacje robocze LAN (10x PC) i firmowe Wi-Fi |
| `20` | `GOSCIE` | `192.168.20.0/24` | `192.168.20.1` | `.50–.250` | `1.1.1.1, 8.8.8.8` | Odizolowane Wi-Fi (wyłącznie Internet) |
| `30` | `SERWERY` | `192.168.30.0/24` | `192.168.30.1` | Wyłączone | `192.168.30.10` | Kontroler domeny AD DS/DNS oraz pliki |
| `40` | `DRUKARKI` | `192.168.40.0/24` | `192.168.40.1` | Wyłączone | `192.168.30.10` | Drukarki sieciowe i MFP |
| `50` | `BACKUP` | `192.168.50.0/24` | Brak (tylko L2) | Wyłączone | Brak | Ruch kopii zapasowych (`Dell NIC2` ↔ `QNAP Port 1`) |
| `99` | `MANAGEMENT` | `192.168.99.0/24` | `192.168.99.1` | Wyłączone | `192.168.30.10` | Zarządzanie urządzeniami, iDRAC, NAS mgmt |
| `999` | `PARKING` | Brak (Blackhole) | Brak | Wyłączone | Brak | Nieużywane porty i Native VLAN na trunkach |

## 2. Wykaz infrastruktury

| Hostname | Model | Rola | Lokalizacja | VLAN | Adres IP |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `RTR-GW-01` | MikroTik RB4011iGS | Router brzegowy, Firewall, DHCP, CAPsMAN | Szafa RACK | `99` | `192.168.99.1` (+ bramy `.1` w 10, 20, 30, 40) |
| `SW-CORE-01` | MikroTik CRS328-24P-4S+RM | Przełącznik dystrybucyjny L2/L3 PoE+ | Szafa RACK | `99` | `192.168.99.2` |
| `AP-PARTER-01` | MikroTik cAP ax (`cAPGi-5HaxD2HaxD`) | Punkt dostępowy Wi-Fi 6 (PoE+) | Parter | `99` | `192.168.99.3` (rozgłasza VLAN 10, 20) |
| `AP-PIETRO-02` | MikroTik cAP ax (`cAPGi-5HaxD2HaxD`) | Punkt dostępowy Wi-Fi 6 (PoE+) | Piętro | `99` | `192.168.99.4` (rozgłasza VLAN 10, 20) |
| `SRV-DC-01` | Dell PowerEdge R730 (`NIC 1`) | Serwer główny: AD DS, DNS, Pliki | Szafa RACK | `30` | `192.168.30.10` |
| `SRV-DC-01-BCK` | Dell PowerEdge R730 (`NIC 2`) | Dedykowany interfejs kopii zapasowych | Szafa RACK | `50` | `192.168.50.10/24` (bez bramy) |
| `SRV-DC-01-IDRAC` | Dell iDRAC (OOB) | Zdalne zarządzanie sprzętowe | Szafa RACK | `99` | `192.168.99.5` |
| `NAS-BCK-01` | QNAP TS-464eU-8G (`Port 1`) | Serwer kopii zapasowych (SMB/NFS/iSCSI) | Szafa RACK | `50` | `192.168.50.20/24` (bez bramy) |
| `NAS-BCK-01-MGMT` | QNAP TS-464eU-8G (`Port 2`) | Panel administracyjny NAS | Szafa RACK | `99` | `192.168.99.6` |

## 3. Stanowiska robocze i peryferia

| Hostname | Model | System / Typ | Lokalizacja | VLAN | Adres IP |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `DES9801`–`DES9810` | Lenovo ThinkCentre neo 50t (10x) | Windows 11 Pro | Biuro | `10` | DHCP (`192.168.10.100–200`) |
| `LEX9150` | Lexmark MS521 | Drukarka laserowa | Biuro | `40` | `192.168.40.10` (statyczny) |
| `LEX9151` | Lexmark CX922de | Urządzenie wielofunkcyjne (MFP) | Biuro | `40` | `192.168.40.11` (statyczny) |

## 4. Mapowanie portów fizycznych

### 4.1. `RTR-GW-01` (MikroTik RB4011iGS)

| Port | Tryb | PVID | Tagowane VLAN-y | Podłączone urządzenie | Uwagi |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `ether1` | WAN | — | — | Modem / Router ISP | Wyjście na Internet (DHCP/Static + NAT) |
| `sfp-sfpplus1` | Trunk | `999` | `10, 20, 30, 40, 99` | `SW-CORE-01` (`sfp-sfpplus1`) | Szkielet 10 Gbps DAC (bez `VLAN 50`) |
| `ether2`–`ether9` | Access | `999` | — | Nieużywane (Parking) | `disabled=yes` |
| `ether10` | Access | `99` | — | Port awaryjny administratora | Lokalny dostęp serwisowy |

### 4.2. `SW-CORE-01` (MikroTik CRS328-24P-4S+RM)

| Port(y) | Tryb | PVID | Tagowane VLAN-y | PoE | Podłączone urządzenie | Uwagi |
| :--- | :--- | :---: | :--- | :---: | :--- | :--- |
| `sfp-sfpplus1` | Trunk | `999` | `10, 20, 30, 40, 99` | Nie | `RTR-GW-01` (`sfp-sfpplus1`) | Uplink 10 Gbps (`VLAN 999` Native) |
| `sfp-sfpplus2`–`4` | Access | `999` | — | Nie | Nieużywane (Parking) | `disabled=yes` |
| `ether1`–`ether10` | Access | `10` | — | Wył. | `DES9801`–`DES9810` | Stanowiska robocze |
| `ether11`–`ether12` | Access | `40` | — | Wył. | `LEX9150`, `LEX9151` | Drukarki sieciowe |
| `ether13` | Access | `30` | — | Wył. | `SRV-DC-01` (`NIC 1`) | Ruch produkcyjny AD/DNS/Pliki |
| `ether14` | Access | `50` | — | Wył. | `SRV-DC-01-BCK` (`NIC 2`) | Interfejs backupu (tylko L2) |
| `ether15` | Access | `99` | — | Wył. | `SRV-DC-01-IDRAC` | Dell iDRAC OOB |
| `ether16` | Access | `50` | — | Wył. | `NAS-BCK-01` (`Port 1`) | QNAP backup (tylko L2) |
| `ether17` | Access | `99` | — | Wył. | `NAS-BCK-01-MGMT` (`Port 2`) | Panel administracyjny QNAP |
| `ether18`–`ether21` | Access | `999` | — | Wył. | Nieużywane (Parking) | `disabled=yes` |
| `ether22` | Access | `99` | — | Wył. | Port serwisowy | Awaryjne podłączenie laptopa admina |
| `ether23` | Trunk | `99` | `10, 20` | Auto-On (PoE+) | `AP-PARTER-01` (`cAP ax`) | Zarządzanie (`PVID 99`) + Wi-Fi (`10, 20`) |
| `ether24` | Trunk | `99` | `10, 20` | Auto-On (PoE+) | `AP-PIETRO-02` (`cAP ax`) | Zarządzanie (`PVID 99`) + Wi-Fi (`10, 20`) |

## 5. Powiązana dokumentacja

* [01-HLD.md](01-HLD.md) — Architektura wysokopoziomowa i cele projektu.
* [03-firewall-acl.md](03-firewall-acl.md) — Macierz reguł firewalla MikroTik.
* [04-verification-checklist.md](04-verification-checklist.md) — Testy L2/L3, Wi-Fi, AD i izolacji.

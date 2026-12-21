[🇬🇧 English](../01-HLD.md) | [🇵🇱 Polski](01-HLD.md)

# HLD — Architektura sieci firmowej (High-Level Design)

## 1. Cel projektu

Zaprojektowanie, wdrożenie oraz przetestowanie bezpiecznej i skalowalnej sieci dla małego przedsiębiorstwa obejmującej:

* 10 stanowisk roboczych (`Windows 11 Pro`, dołączonych do domeny),
* 2 punkty dostępowe Wi-Fi 6 zasilane przez PoE+ (parter i piętro),
* 2 drukarki sieciowe (wydzielone do osobnej podsieci),
* serwerownię (szafa RACK) z routerem brzegowym, zarządzalnym switchem PoE+, serwerem głównym (AD DS/DNS/Pliki) oraz serwerem kopii zapasowych NAS.

## 2. Główne komponenty

| Warstwa | Urządzenie / Platforma | Rola |
| :--- | :--- | :--- |
| Router brzegowy / Firewall | MikroTik RB4011iGS (`RTR-GW-01`) | Brama domyślna dla rutowanych VLAN-ów, NAT, firewall, DHCP, CAPsMAN |
| Przełącznik rdzeniowy L2/L3 | MikroTik CRS328-24P-4S+RM (`SW-CORE-01`) | Segmentacja 802.1Q, zasilanie PoE+, izolacja backupu L2, agregacja 10G SFP+ |
| Punkty dostępowe Wi-Fi | 2x MikroTik cAP ax (`AP-PARTER-01`, `AP-PIETRO-02`) | Wi-Fi 6 z szybkim roamingiem `802.11r/k/v` zarządzane przez CAPsMAN |
| Serwer główny | Dell PowerEdge R730 (`SRV-DC-01`) | Active Directory (AD DS), wewnętrzny DNS, udziały plików, iDRAC OOB |
| Magazyn kopii zapasowych | QNAP TS-464eU-8G (`NAS-BCK-01`) | Dedykowany cel backupu (`VLAN 50`) oraz interfejs zarządzający (`VLAN 99`) |

## 3. Kluczowe mechanizmy architektury

1. **Segmentacja IEEE 802.1Q VLAN:** ścisłe rozdzielenie ruchu pracowników, gości, serwerów, drukarek, backupu, zarządzania oraz nieużywanych portów.
2. **Dedykowana sieć Backup tylko w L2 (`VLAN 50`):** bezpośrednia izolacja warstwy L2 między `Dell PowerEdge R730 (NIC 2)` a `QNAP TS-464eU-8G (Port 1)` na `SW-CORE-01` **bez bramy domyślnej** i **bez trunkowania do routera** (ochrona przed ransomware).
3. **Hardening portów (`VLAN 999` — Parking):** wszystkie wolne porty switcha przypisano do `VLAN 999` (brak routingu L3) i wyłączono administracyjnie (`disabled=yes`). `PVID 999` pełni rolę Native VLAN na głównym trunku 10 Gbps.
4. **Łącze szkieletowe 10 Gbps (SFP+):** kabel DAC łączący `RTR-GW-01` (`RB4011iGS`) z `SW-CORE-01` (`CRS328-24P-4S+RM`).
5. **Centralne Wi-Fi (CAPsMAN):** kontroler na routerze `RTR-GW-01` zarządzający obydwoma punktami `cAP ax` z obsługą `802.11r/k/v`.
6. **Centralna tożsamość (Active Directory):** `SRV-DC-01` dostarcza AD DS, DNS, udziały plików oraz GPO, wspierane przez skrypt PowerShell (`scripts/Import_usersAD.ps1`).

## 4. Strefy bezpieczeństwa (VLAN)

* **VLAN 10 — `PRACOWNICY` (`192.168.10.0/24`):** stanowiska robocze LAN (10x PC) oraz firmowe Wi-Fi.
* **VLAN 20 — `GOSCIE` (`192.168.20.0/24`):** odizolowane Wi-Fi dla gości (tylko dostęp do Internetu; publiczny DNS `1.1.1.1`, `8.8.8.8`).
* **VLAN 30 — `SERWERY` (`192.168.30.0/24`):** produkcyjny AD DS, DNS oraz udziały plików.
* **VLAN 40 — `DRUKARKI` (`192.168.40.0/24`):** drukarki sieciowe i urządzenia wielofunkcyjne.
* **VLAN 50 — `BACKUP` (`192.168.50.0/24`):** odizolowany ruch kopii zapasowych w L2 (`NIC 2` ↔ `QNAP Port 1`, bez routingu).
* **VLAN 99 — `MANAGEMENT` (`192.168.99.0/24`):** interfejsy zarządzające urządzeń sieciowych, `iDRAC` oraz `NAS`.
* **VLAN 999 — `PARKING` (Blackhole):** nieużywane porty oraz Native VLAN (`PVID`) na trunkach.

## 5. Polityka przepływu ruchu

* Domyślna polityka międzystrefowa: **DENY ALL** (jawna reguła `drop` na końcu łańcucha `forward`).
* `VLAN 10` → AD/DNS/SMB w `VLAN 30`; porty drukowania w `VLAN 40`; Internet (WAN).
* `VLAN 20` → wyłącznie Internet (WAN); brak dostępu do podsieci wewnętrznych RFC1918.
* `VLAN 50` → wyłącznie ruch wewnątrz L2 (`192.168.50.10` ↔ `192.168.50.20`).
* `VLAN 99` → ograniczony dostęp administracyjny (lokalne porty serwisowe `ether10` na routerze / `ether22` na switchu).

## 6. Powiązana dokumentacja

* [02-LLD.md](02-LLD.md) — plan IPAM, inwentaryzacja sprzętu oraz mapowanie portów fizycznych.
* [03-firewall-acl.md](03-firewall-acl.md) — macierz reguł firewalla MikroTik.
* [04-verification-checklist.md](04-verification-checklist.md) — testy L2/L3, Wi-Fi, AD i izolacji.

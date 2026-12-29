[🇬🇧 English](README.md) | [🇵🇱 Polski](README.pl.md)

# Projekt i wdrożenie sieci firmowej — MikroTik VLAN, Wi-Fi 6 i Active Directory

Dokumentacja architektoniczna, zanonimizowane eksporty konfiguracji RouterOS oraz skrypty automatyzacji dla segmentowanej sieci małego przedsiębiorstwa opartej o **MikroTik (RB4011iGS, CRS328-24P-4S+RM, cAP ax)**, **Dell PowerEdge R730 (Active Directory / DNS)** oraz **QNAP TS-464eU-8G (NAS do kopii zapasowych)**.

> **Uwaga dotycząca anonimizacji:** Nazwy hostów, prywatne podsieci RFC1918 oraz eksporty konfiguracji zostały zanonimizowane na potrzeby publikacji w repozytorium. Przed każdym commitem upewnij się, że nie publikujesz haseł, kluczy PSK/VPN ani publicznych adresów IP.

## Podsumowanie wykonawcze (dla rekruterów i Tech Leadów)

* **Zakres:** Zaprojektowanie i wdrożenie segmentowanej sieci firmowej dla 10 stanowisk roboczych Windows 11 Pro, 2 punktów dostępowych Wi-Fi 6 (PoE+), 2 drukarek sieciowych, usług AD DS/DNS oraz odizolowanego magazynu kopii zapasowych.
* **Kluczowe decyzje architektoniczne:**
  * **Łącze szkieletowe 10 Gbps (SFP+):** połączenie `RTR-GW-01` (`RB4011iGS`) ↔ `SW-CORE-01` (`CRS328-24P-4S+RM`) dla szybkiego routingu międzystrefowego.
  * **Izolacja backupu w warstwie L2 (`VLAN 50`):** dedykowane połączenie `Dell NIC2` ↔ `QNAP Port 1` na switchu bez bramy domyślnej i bez przesyłania tego VLAN-u na trunku do routera.
  * **Hardening portów (`VLAN 999` — Parking):** nieużywane porty są administracyjnie wyłączone (`disabled=yes`) i przypisane do czarnej dziury VLAN; `PVID 999` pełni rolę Native VLAN na trunkach.
  * **Centralne Wi-Fi (CAPsMAN):** 2 punkty dostępowe `cAP ax` (`AP-PARTER-01`, `AP-PIETRO-02`) z szybkim roamingiem (`802.11r/k/v`) dla sieci firmowej (`VLAN 10`) i gościnnej (`VLAN 20`).
  * **Tożsamość i automatyzacja:** kontroler domeny Active Directory / DNS na `SRV-DC-01` wspierany przez skrypt PowerShell do masowego importu użytkowników (`scripts/Import_usersAD.ps1`).

## Topologia (HLD)

![Schemat topologii sieci firmowej](diagrams/network-topology.png)

*Plik źródłowy (edytowalny):* [`diagrams/network-topology.drawio`](diagrams/network-topology.drawio)

## Stos technologiczny

| Warstwa | Urządzenie / Platforma | Rola |
| :--- | :--- | :--- |
| Router brzegowy | MikroTik RB4011iGS (`RTR-GW-01`) | Routing międzystrefowy, firewall, DHCP, CAPsMAN |
| Przełącznik rdzeniowy | MikroTik CRS328-24P-4S+RM (`SW-CORE-01`) | Segmentacja 802.1Q, PoE+, izolacja backupu L2 |
| Sieć bezprzewodowa | MikroTik cAP ax (`AP-PARTER-01`, `AP-PIETRO-02`) | Punkty dostępowe Wi-Fi 6 (parter i piętro) |
| Serwer / Tożsamość | Dell PowerEdge R730 (`SRV-DC-01`) | AD DS, DNS, udziały plików, zarządzanie iDRAC OOB |
| Kopie zapasowe | QNAP TS-464eU-8G (`NAS-BCK-01`) | Dedykowany cel backupu (`VLAN 50`) i mgmt (`VLAN 99`) |
| Automatyzacja | PowerShell (`Import_usersAD.ps1`) | Masowe zakładanie kont użytkowników w AD |

## VLAN & IPAM Overview

| ID VLAN | Nazwa sieci | Podsieć / Maska | Brama domyślna | Zakres DHCP | DNS (DHCP) | Przeznaczenie i polityka |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| `10` | `PRACOWNICY` | `192.168.10.0/24` | `192.168.10.1` | `.100–.200` | `192.168.30.10` | Stacje robocze LAN (10x PC) i firmowe Wi-Fi |
| `20` | `GOSCIE` | `192.168.20.0/24` | `192.168.20.1` | `.50–.250` | `1.1.1.1, 8.8.8.8` | Odizolowane Wi-Fi (wyłącznie Internet) |
| `30` | `SERWERY` | `192.168.30.0/24` | `192.168.30.1` | Wyłączone | `192.168.30.10` | Kontroler domeny AD DS/DNS oraz pliki |
| `40` | `DRUKARKI` | `192.168.40.0/24` | `192.168.40.1` | Wyłączone | `192.168.30.10` | Drukarki sieciowe i MFP |
| `50` | `BACKUP` | `192.168.50.0/24` | Brak (tylko L2) | Wyłączone | Brak | Ruch kopii zapasowych (`Dell NIC2` ↔ `QNAP Port 1`) |
| `99` | `MANAGEMENT` | `192.168.99.0/24` | `192.168.99.1` | Wyłączone | `192.168.30.10` | Zarządzanie urządzeniami, iDRAC, NAS mgmt |
| `999` | `PARKING` | Brak (Blackhole) | Brak | Wyłączone | Brak | Nieużywane porty i Native VLAN na trunkach |

## Spis dokumentacji (Documentation Index)

* [01-HLD.md](docs/pl/01-HLD.md) — cele projektu, strefy bezpieczeństwa VLAN i główne założenia przepływu ruchu.
* [02-LLD.md](docs/pl/02-LLD.md) — plan adresacji IPAM, inwentaryzacja sprzętu oraz mapowanie portów fizycznych (`RTR-GW-01` i `SW-CORE-01`).
* [03-firewall-acl.md](docs/pl/03-firewall-acl.md) — polityka międzystrefowa MikroTik (`chain=forward`) oraz reguły dla AD/DNS i drukowania.
* [04-verification-checklist.md](docs/pl/04-verification-checklist.md) — plan testów pozytywnych i negatywnych dla warstw L2/L3, Wi-Fi, AD oraz izolacji backupu.

## Struktura repozytorium

```text
├── README.md                         # Wersja EN (domyślna)
├── README.pl.md                      # Wersja PL
├── docs/
│   ├── 01-HLD.md                     # EN — High-Level Design
│   ├── 02-LLD.md                     # EN — Low-Level Design
│   ├── 03-firewall-acl.md            # EN — Macierz reguł firewalla
│   ├── 04-verification-checklist.md  # EN — Checklista testów
│   └── pl/
│       ├── 01-HLD.md                 # PL — Architektura wysokopoziomowa
│       ├── 02-LLD.md                 # PL — Projekt szczegółowy (IPAM i porty)
│       ├── 03-firewall-acl.md        # PL — Macierz reguł firewalla
│       └── 04-verification-checklist.md # PL — Checklista weryfikacyjna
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

## Topologia sieci

![Topologia sieci firmowej GNS3](docs/screenshots/01-topology/01_GNS3_Topologia.webp)

*Rys. 1. Topologia logiczna sieci firmowej
z segmentacją VLAN w środowisku GNS3.*


## Higiena bezpieczeństwa i eksploatacji

* Jawna polityka *default-deny* dla ruchu międzystrefowego z całkowitym wykluczeniem `VLAN 50` z trunków routera.
* Dedykowana płaszczyzna zarządzania `VLAN 99` z lokalnymi portami serwisowymi (`ether10` na routerze, `ether22` na switchu).
* Weryfikacja eksportów `.rsc` i skryptów przed wysłaniem ich do repozytorium.

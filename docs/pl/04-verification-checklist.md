[🇬🇧 English](../04-verification-checklist.md) | [🇵🇱 Polski](04-verification-checklist.md)

# Checklista weryfikacyjna — Sieć firmowa MikroTik i AD

## Metadane testu

* **Data:** `RRRR-MM-DD`
* **Zmiana / Commit:** `<hash commita lub numer zmiany>`
* **Testujący:** `<imię>`

---

## 1. Warstwa L2 i hardening (`SW-CORE-01` & `RTR-GW-01`)

* \[ \] Zweryfikuj, że `VLAN 10, 20, 30, 40, 50, 99, 999` istnieją w tablicy bridge VLAN na `CRS328`.
* \[ \] Zweryfikuj, że trunk `sfp-sfpplus1` przenosi `10, 20, 30, 40, 99` z `PVID 999` i **nie przenosi** `VLAN 50`.
* \[ \] Zweryfikuj, że nieużywane porty (`RTR-GW-01 ether2–9`, `SW-CORE-01 sfp-sfpplus2–4, ether18–21`) mają `PVID 999` i `disabled=yes`.
* \[ \] Zweryfikuj, że `PoE+` jest aktywne na portach `ether23` i `ether24` zasilających `AP-PARTER-01` oraz `AP-PIETRO-02`.

## 2. Izolacja sieci backupu (`VLAN 50`)

* \[ \] **PASS:** `192.168.50.10` (`SRV-DC-01-BCK`) łączy się z `192.168.50.20` (`NAS-BCK-01`).
* \[ \] **BLOCK:** `DES9801` (`VLAN 10`) nie może spingować ani połączyć się z `192.168.50.10` oraz `192.168.50.20`.
* \[ \] **VERIFY:** Ani `SRV-DC-01-BCK`, ani `NAS-BCK-01` nie mają skonfigurowanej bramy domyślnej.

## 3. Ruch międzystrefowy, AD DS i drukowanie

* \[ \] **PASS:** `DES9801`–`DES9810` otrzymują adresy z DHCP (`192.168.10.100–200`) z DNS `192.168.30.10`.
* \[ \] **PASS:** Stacje robocze uwierzytelniają się w Active Directory (`SRV-DC-01`) i stosują polityki GPO.
* \[ \] **PASS:** Stacje robocze drukują na `LEX9150` (`192.168.40.10`) i `LEX9151` (`192.168.40.11`).
* \[ \] **BLOCK:** `VLAN 10` nie ma dostępu do `VLAN 99` (`192.168.99.1–6`).

## 4. Wi-Fi (CAPsMAN) i izolacja gości (`VLAN 20`)

* \[ \] **PASS:** Oba punkty dostępowe `cAP ax` rejestrują się w CAPsMAN na `RTR-GW-01` i obsługują płynny roaming (`802.11r/k/v`).
* \[ \] **PASS:** Klient gościnny otrzymuje adres z `192.168.20.50–250` z DNS `1.1.1.1 / 8.8.8.8` i ma dostęp do Internetu.
* \[ \] **BLOCK:** Klient gościnny nie może osiągnąć `VLAN 10, 30, 40, 50, 99`.

## 5. Powiązana dokumentacja

* [01-HLD.md](01-HLD.md) — Architektura wysokopoziomowa i cele projektu.
* [02-LLD.md](02-LLD.md) — Plan IPAM, inwentaryzacja sprzętu oraz mapowanie portów fizycznych.
* [03-firewall-acl.md](03-firewall-acl.md) — Macierz reguł firewalla MikroTik.

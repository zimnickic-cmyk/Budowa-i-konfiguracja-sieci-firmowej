[🇬🇧 English](../03-firewall-acl.md) | [🇵🇱 Polski](03-firewall-acl.md)

# Macierz reguł firewalla — MikroTik RB4011iGS (`RTR-GW-01`)

> **Model polityki:** Inspekcja stanowa (`accept established,related,untracked`, `drop invalid`), jawne reguły zezwalające dla ruchu międzystrefowego oraz końcowa reguła `drop all` na końcu łańcucha `forward`.

## Reguły międzystrefowe (`chain=forward`)

| Kolejność | Strefa / Źródło | Strefa / Cel | Protokół / Porty | Akcja | Uzasadnienie |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 1 | Any | Any | `established, related, untracked` | **ACCEPT** | Ruch powrotny dla dozwolonych połączeń |
| 2 | Any | Any | `invalid` | **DROP** | Odrzucanie uszkodzonych/nieprawidłowych pakietów |
| 3 | `VLAN 10` (`192.168.10.0/24`) | `SRV-DC-01` (`192.168.30.10`) | UDP/TCP `53, 88, 389, 445, 464`, TCP `135, 636, 3268-3269`, UDP `123`, Dynamic RPC `49152-65535` | **ACCEPT** | Active Directory, Kerberos, LDAP, DNS, NTP i SMB |
| 4 | `VLAN 10` (`192.168.10.0/24`) | `VLAN 40` (`192.168.40.10-11`) | TCP `9100, 631, 443, 80` *(dostosuj do sterownika Lexmark)* | **ACCEPT** | Drukowanie firmowe i podgląd statusu |
| 5 | `VLAN 10` (`192.168.10.0/24`) | `WAN` | Any | **ACCEPT** | Dostęp pracowników do Internetu |
| 6 | `VLAN 20` (`192.168.20.0/24`) | `RFC1918` (`192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12`) | Any | **DROP** | Ścisła izolacja gości od sieci wewnętrznej |
| 7 | `VLAN 20` (`192.168.20.0/24`) | `WAN` | Any | **ACCEPT** | Internet dla gości (publiczny DNS `1.1.1.1, 8.8.8.8`) |
| 8 | `VLAN 30` (`192.168.30.0/24`) | `WAN` | UDP/TCP `53, 123`, TCP `80, 443` | **ACCEPT** | Aktualizacje serwera, czas NTP, DNS forward |
| 9 | `VLAN 99` (`192.168.99.0/24`) | `VLAN 30` (`192.168.30.10`) | UDP/TCP `53` | **ACCEPT** | Wewnętrzne rozwiązywanie nazw DNS (opcjonalnie) |
| 10 | `VLAN 99` (`192.168.99.0/24`) | Wszystkie VLAN-y | Any (autoryzowana sesja admina) | **ACCEPT** | Diagnostyka i administracja siecią |
| 11 | `Any` | `VLAN 99` (`192.168.99.0/24`) | Any | **DROP** | Blokada dostępu do zarządzania z innych stref |
| 12 | `Any` | `Any` | Any | **DROP** | Domyślna blokada pozostałego ruchu międzystrefowego |

*Uwaga: `VLAN 50` (`BACKUP`) nie posiada interfejsu L3 na `RTR-GW-01`; cały ruch backupu odbywa się wyłącznie w warstwie L2 na przełączniku `SW-CORE-01`.*

## Powiązana dokumentacja

* [01-HLD.md](01-HLD.md) — Architektura wysokopoziomowa i cele projektu.
* [02-LLD.md](02-LLD.md) — Plan IPAM, inwentaryzacja sprzętu oraz mapowanie portów fizycznych.
* [04-verification-checklist.md](04-verification-checklist.md) — Testy L2/L3, Wi-Fi, AD i izolacji.

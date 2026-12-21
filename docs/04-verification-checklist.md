[🇬🇧 English](04-verification-checklist.md) | [🇵🇱 Polski](pl/04-verification-checklist.md)

# Verification Checklist — Corporate MikroTik & AD Network

## Test Metadata

* **Date:** `YYYY-MM-DD`
* **Change / Commit:** `<git-commit-hash or ticket>`
* **Tester:** `<name>`

---

## 1. Layer 2 & Hardening (`SW-CORE-01` & `RTR-GW-01`)

* \[ \] Verify `VLAN 10, 20, 30, 40, 50, 99, 999` exist in the bridge VLAN table on `CRS328`.
* \[ \] Verify `sfp-sfpplus1` trunk carries `10, 20, 30, 40, 99` with `PVID 999` and **does not** carry `VLAN 50`.
* \[ \] Verify unused ports (`RTR-GW-01 ether2–9`, `SW-CORE-01 sfp-sfpplus2–4, ether18–21`) are assigned to `VLAN 999` and `disabled=yes`.
* \[ \] Verify `PoE+` is active on `ether23` and `ether24` powering `AP-PARTER-01` and `AP-PIETRO-02`.

## 2. Backup Network Isolation (`VLAN 50`)

* \[ \] **PASS:** `192.168.50.10` (`SRV-DC-01-BCK`) reaches `192.168.50.20` (`NAS-BCK-01`).
* \[ \] **BLOCK:** `DES9801` (`VLAN 10`) cannot ping or connect to `192.168.50.10` or `192.168.50.20`.
* \[ \] **VERIFY:** Neither `SRV-DC-01-BCK` nor `NAS-BCK-01` has a default gateway configured.

## 3. Inter-VLAN, AD DS & Printing

* \[ \] **PASS:** `DES9801`–`DES9810` receive DHCP leases in `192.168.10.100–200` with DNS `192.168.30.10`.
* \[ \] **PASS:** Workstations authenticate to Active Directory (`SRV-DC-01`) and apply GPOs.
* \[ \] **PASS:** Workstations print to `LEX9150` (`192.168.40.10`) and `LEX9151` (`192.168.40.11`).
* \[ \] **BLOCK:** `VLAN 10` cannot reach `VLAN 99` (`192.168.99.1–6`).

## 4. Wi-Fi (CAPsMAN) & Guest Isolation (`VLAN 20`)

* \[ \] **PASS:** Both `cAP ax` APs register to CAPsMAN on `RTR-GW-01` and roam smoothly (`802.11r/k/v`).
* \[ \] **PASS:** Guest client receives DHCP in `192.168.20.50–250` with DNS `1.1.1.1 / 8.8.8.8` and reaches the Internet.
* \[ \] **BLOCK:** Guest client cannot reach `VLAN 10, 30, 40, 50, 99`.

## 5. Related Documentation

* [01-HLD.md](01-HLD.md) — High-Level Design and architectural goals.
* [02-LLD.md](02-LLD.md) — IPAM plan, hardware inventory, and physical port mappings.
* [03-firewall-acl.md](03-firewall-acl.md) — MikroTik inter-VLAN firewall matrix.



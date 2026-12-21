[🇬🇧 English](03-firewall-acl.md) | [🇵🇱 Polski](pl/03-firewall-acl.md)

# Firewall Matrix — MikroTik RB4011iGS (`RTR-GW-01`)

> **Policy Model:** Stateful inspection (`accept established,related,untracked`, `drop invalid`), explicit inter-VLAN allow rules, and a final `drop all` rule at the end of the `forward` chain.

## Inter-VLAN Rules (`chain=forward`)

| Order | Src Zone / Address | Dst Zone / Address | Protocol / Ports | Action | Justification |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 1 | Any | Any | `established, related, untracked` | **ACCEPT** | Return traffic for permitted flows |
| 2 | Any | Any | `invalid` | **DROP** | Drop malformed/invalid packets |
| 3 | `VLAN 10` (`192.168.10.0/24`) | `SRV-DC-01` (`192.168.30.10`) | UDP/TCP `53, 88, 389, 445, 464`, TCP `135, 636, 3268-3269`, UDP `123`, Dynamic RPC `49152-65535` | **ACCEPT** | Active Directory, Kerberos, LDAP, DNS, NTP & SMB |
| 4 | `VLAN 10` (`192.168.10.0/24`) | `VLAN 40` (`192.168.40.10-11`) | TCP `9100, 631, 443, 80` *(adjust per Lexmark driver)* | **ACCEPT** | Corporate printing & web status |
| 5 | `VLAN 10` (`192.168.10.0/24`) | `WAN` | Any | **ACCEPT** | Employee Internet access |
| 6 | `VLAN 20` (`192.168.20.0/24`) | `RFC1918` (`192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12`) | Any | **DROP** | Strict guest isolation from internal network |
| 7 | `VLAN 20` (`192.168.20.0/24`) | `WAN` | Any | **ACCEPT** | Guest Internet egress (public DNS `1.1.1.1, 8.8.8.8`) |
| 8 | `VLAN 30` (`192.168.30.0/24`) | `WAN` | UDP/TCP `53, 123`, TCP `80, 443` | **ACCEPT** | Server updates, time sync, DNS forwarding |
| 9 | `VLAN 99` (`192.168.99.0/24`) | `VLAN 30` (`192.168.30.10`) | UDP/TCP `53` | **ACCEPT** | Internal DNS resolution (optional) |
| 10 | `VLAN 99` (`192.168.99.0/24`) | All VLANs | Any (authorized admin session) | **ACCEPT** | Management plane diagnostics & troubleshooting |
| 11 | `Any` | `VLAN 99` (`192.168.99.0/24`) | Any | **DROP** | Block non-MGMT zones from management plane |
| 12 | `Any` | `Any` | Any | **DROP** | Default-deny all other inter-VLAN traffic |

*Note: `VLAN 50` (`BACKUP`) has no L3 interface on `RTR-GW-01`; all backup traffic stays strictly inside `SW-CORE-01` at Layer 2.*

## Related Documentation

* [01-HLD.md](01-HLD.md) — High-Level Design and architectural goals.
* [02-LLD.md](02-LLD.md) — IPAM plan, hardware inventory, and physical port mappings.
* [04-verification-checklist.md](04-verification-checklist.md) — L2/L3, Wi-Fi, AD, and negative isolation tests.

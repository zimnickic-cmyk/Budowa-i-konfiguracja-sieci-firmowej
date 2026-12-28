# dec/28/2026 00:43:20 by RouterOS 7.8
# software id =
#
/interface bridge
add admin-mac=0C:3F:0E:EB:00:02 auto-mac=no comment="LAN VLAN Bridge" frame-types=admit-only-vlan-tagged name=BR-LAN pvid=999 vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="WAN - ISP-NAT"
set [ find default-name=ether2 ] comment="TRUNK - SW-CORE-01"
set [ find default-name=ether3 ] comment="ACCESS VLAN99 - PC-ADMIN-LOCAL"
set [ find default-name=ether4 ] comment="PARKING VLAN999 - UNUSED" disabled=yes
/interface vlan
add comment="Staff Network" interface=BR-LAN name=VLAN10-STAFF vlan-id=10
add comment="Guest Network" interface=BR-LAN name=VLAN20-GUEST vlan-id=20
add comment="Server Network" interface=BR-LAN name=VLAN30-SERVERS vlan-id=30
add comment="Printer Network" interface=BR-LAN name=VLAN40-PRINTERS vlan-id=40
add comment="Management Network" interface=BR-LAN name=VLAN99-MGMT vlan-id=99
/disk
set slot1 slot=slot1
set slot2 slot=slot2
set slot3 slot=slot3
/interface list
add comment="External Network Interfaces" name=WAN
add comment="Internal Routed VLAN Interfaces" name=LAN
add comment="Management Interfaces" name=MGMT
/interface wireless security-profiles
set [ find default=yes ] supplicant-identity=MikroTik
/ip pool
add name=POOL-STAFF ranges=192.168.10.100-192.168.10.200
add name=POOL-GUEST ranges=192.168.20.50-192.168.20.250
/ip dhcp-server
add address-pool=POOL-STAFF interface=VLAN10-STAFF lease-time=8h name=DHCP-STAFF
add address-pool=POOL-GUEST interface=VLAN20-GUEST lease-time=4h name=DHCP-GUEST
/port
set 0 name=serial0
/interface bridge port
add bridge=BR-LAN edge=no frame-types=admit-only-vlan-tagged interface=ether2 pvid=999
add bpdu-guard=yes bridge=BR-LAN edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether3 pvid=99
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ip settings
set send-redirects=no tcp-syncookies=yes
/ipv6 settings
set accept-redirects=no accept-router-advertisements=no forward=no
/interface bridge vlan
add bridge=BR-LAN comment="VLAN10 - STAFF" tagged=BR-LAN,ether2 vlan-ids=10
add bridge=BR-LAN comment="VLAN20 - GUEST" tagged=BR-LAN,ether2 vlan-ids=20
add bridge=BR-LAN comment="VLAN30 - SERVERS" tagged=BR-LAN,ether2 vlan-ids=30
add bridge=BR-LAN comment="VLAN40 - PRINTERS" tagged=BR-LAN,ether2 vlan-ids=40
add bridge=BR-LAN comment="VLAN99 - MANAGEMENT" tagged=BR-LAN,ether2 untagged=ether3 vlan-ids=99
/interface list member
add interface=ether1 list=WAN
add interface=VLAN10-STAFF list=LAN
add interface=VLAN20-GUEST list=LAN
add interface=VLAN30-SERVERS list=LAN
add interface=VLAN40-PRINTERS list=LAN
add interface=VLAN99-MGMT list=LAN
add interface=VLAN99-MGMT list=MGMT
/ip address
add address=192.168.10.1/24 comment="Gateway STAFF" interface=VLAN10-STAFF network=192.168.10.0
add address=192.168.20.1/24 comment="Gateway GUEST" interface=VLAN20-GUEST network=192.168.20.0
add address=192.168.30.1/24 comment="Gateway SERVERS" interface=VLAN30-SERVERS network=192.168.30.0
add address=192.168.40.1/24 comment="Gateway PRINTERS" interface=VLAN40-PRINTERS network=192.168.40.0
add address=192.168.99.1/24 comment="Gateway MANAGEMENT" interface=VLAN99-MGMT network=192.168.99.0
/ip dhcp-client
add interface=ether1 use-peer-dns=no use-peer-ntp=no
/ip dhcp-server network
add address=192.168.10.0/24 comment="DHCP Network - STAFF" dns-server=192.168.30.10 gateway=192.168.10.1 netmask=24
add address=192.168.20.0/24 comment="DHCP Network - GUEST" dns-server=1.1.1.1,8.8.8.8 gateway=192.168.20.1 netmask=24
/ip dns
set servers=1.1.1.1,8.8.8.8
/ip firewall address-list
add address=192.168.99.100 comment=PC-ADMIN list=ADMIN-HOSTS
add address=192.168.99.101 comment=PC-ADMIN-LOCAL list=ADMIN-HOSTS
add address=10.0.0.0/8 list=RFC1918
add address=172.16.0.0/12 list=RFC1918
add address=192.168.0.0/16 list=RFC1918
add address=192.168.30.10 comment="SRV-DC-01 PRODUCTION" list=AD-SERVER
add address=192.168.40.10 comment=LEX9150 list=PRINTER-HOSTS
add address=192.168.40.11 comment=LEX9151 list=PRINTER-HOSTS
add address=192.168.10.0/24 comment=STAFF list=ROUTED-LANS
add address=192.168.20.0/24 comment=GUEST list=ROUTED-LANS
add address=192.168.30.0/24 comment=SERVERS list=ROUTED-LANS
add address=192.168.40.0/24 comment=PRINTERS list=ROUTED-LANS
add address=192.168.99.0/24 comment=MANAGEMENT list=ROUTED-LANS
add address=192.168.10.0/24 comment="NAT - STAFF" list=NAT-SOURCES
add address=192.168.20.0/24 comment="NAT - GUEST" list=NAT-SOURCES
add address=192.168.30.0/24 comment="NAT - SERVERS" list=NAT-SOURCES
/ip firewall filter
add action=accept chain=input comment="INPUT - Allow established and related" connection-state=established,related,untracked
add action=drop chain=input comment="INPUT - Drop invalid" connection-state=invalid
add action=accept chain=input comment="INPUT - Allow WAN DHCP Client" dst-port=68 in-interface-list=WAN protocol=udp src-port=67
add action=accept chain=input comment="INPUT - Allow DHCP STAFF" dst-port=67 in-interface=VLAN10-STAFF protocol=udp src-port=68
add action=accept chain=input comment="INPUT - Allow DHCP GUEST" dst-port=67 in-interface=VLAN20-GUEST protocol=udp src-port=68
add action=accept chain=input comment="INPUT - Allow SSH and Winbox from admins" dst-port=22,8291 in-interface-list=MGMT protocol=tcp src-address-list=ADMIN-HOSTS
add action=accept chain=input comment="INPUT - Allow ICMP from MGMT" in-interface-list=MGMT protocol=icmp src-address=192.168.99.0/24
add action=accept chain=input comment="INPUT - Allow ping STAFF gateway" dst-address=192.168.10.1 icmp-options=8:0 in-interface=VLAN10-STAFF protocol=icmp src-address=192.168.10.0/24
add action=accept chain=input comment="INPUT - Allow ping GUEST gateway" dst-address=192.168.20.1 icmp-options=8:0 in-interface=VLAN20-GUEST protocol=icmp src-address=192.168.20.0/24
add action=accept chain=input comment="INPUT - Allow ping SERVERS gateway" dst-address=192.168.30.1 icmp-options=8:0 in-interface=VLAN30-SERVERS protocol=icmp src-address=192.168.30.0/24
add action=accept chain=input comment="INPUT - Allow ping PRINTERS gateway" dst-address=192.168.40.1 icmp-options=8:0 in-interface=VLAN40-PRINTERS protocol=icmp src-address=192.168.40.0/24
add action=accept chain=input comment="INPUT - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=192.168.99.0/24
add action=drop chain=input comment="INPUT - Drop all other traffic"
add action=drop chain=forward comment="FORWARD - Protect isolated BACKUP VLAN" dst-address=192.168.50.0/24
add action=accept chain=forward comment="FORWARD - Allow established and related" connection-state=established,related,untracked
add action=drop chain=forward comment="FORWARD - Drop invalid" connection-state=invalid
add action=accept chain=forward comment="FORWARD - STAFF to AD TCP" connection-state=new dst-address-list=AD-SERVER dst-port=53,88,135,389,445,464,636,3268-3269,49152-65535 in-interface=VLAN10-STAFF out-interface=VLAN30-SERVERS protocol=tcp src-address=192.168.10.0/24
add action=accept chain=forward comment="FORWARD - STAFF to AD UDP" connection-state=new dst-address-list=AD-SERVER dst-port=53,88,123,389,464 in-interface=VLAN10-STAFF out-interface=VLAN30-SERVERS protocol=udp src-address=192.168.10.0/24
add action=accept chain=forward comment="FORWARD - STAFF to PRINTERS" connection-state=new dst-address-list=PRINTER-HOSTS dst-port=80,443,631,9100 in-interface=VLAN10-STAFF out-interface=VLAN40-PRINTERS protocol=tcp src-address=192.168.10.0/24
add action=drop chain=forward comment="FORWARD - Block LAN to private networks via WAN" dst-address-list=RFC1918 in-interface-list=LAN out-interface-list=WAN
add action=accept chain=forward comment="FORWARD - STAFF to Internet" connection-state=new in-interface=VLAN10-STAFF out-interface-list=WAN src-address=192.168.10.0/24
add action=drop chain=forward comment="FORWARD - Block GUEST to RFC1918" dst-address-list=RFC1918 in-interface=VLAN20-GUEST
add action=accept chain=forward comment="FORWARD - GUEST to Internet" connection-state=new in-interface=VLAN20-GUEST out-interface-list=WAN src-address=192.168.20.0/24
add action=accept chain=forward comment="FORWARD - SERVERS to Internet TCP" connection-state=new dst-port=53,80,443 in-interface=VLAN30-SERVERS out-interface-list=WAN protocol=tcp src-address=192.168.30.0/24
add action=accept chain=forward comment="FORWARD - SERVERS to Internet UDP" connection-state=new dst-port=53,123 in-interface=VLAN30-SERVERS out-interface-list=WAN protocol=udp src-address=192.168.30.0/24
add action=accept chain=forward comment="FORWARD - MGMT to DNS TCP" connection-state=new dst-address-list=AD-SERVER dst-port=53 in-interface-list=MGMT out-interface=VLAN30-SERVERS protocol=tcp src-address=192.168.99.0/24
add action=accept chain=forward comment="FORWARD - MGMT to DNS UDP" connection-state=new dst-address-list=AD-SERVER dst-port=53 in-interface-list=MGMT out-interface=VLAN30-SERVERS protocol=udp src-address=192.168.99.0/24
add action=accept chain=forward comment="FORWARD - Allow admins to routed VLANs" connection-state=new dst-address-list=ROUTED-LANS in-interface-list=MGMT out-interface-list=LAN src-address-list=ADMIN-HOSTS
add action=drop chain=forward comment="FORWARD - Protect MGMT VLAN" out-interface-list=MGMT
add action=drop chain=forward comment="FORWARD - Drop all other traffic"
/ip firewall nat
add action=masquerade chain=srcnat comment="NAT - Authorized VLANs to Internet" out-interface-list=WAN src-address-list=NAT-SOURCES
/ip service
set telnet disabled=yes
set ftp disabled=yes
set www disabled=yes
set ssh address=192.168.99.100/32,192.168.99.101/32
set api disabled=yes
set winbox address=192.168.99.100/32,192.168.99.101/32
set api-ssl disabled=yes
/ip ssh
set strong-crypto=yes
/ipv6 firewall filter
add action=accept chain=input comment="IPV6 INPUT - Allow established and related" connection-state=established,related
add action=drop chain=input comment="IPV6 INPUT - Drop invalid" connection-state=invalid
add action=accept chain=input comment="IPV6 INPUT - Allow ICMPv6 from MGMT" in-interface-list=MGMT protocol=icmpv6
add action=accept chain=input comment="IPV6 INPUT - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=fe80::/10
add action=drop chain=input comment="IPV6 INPUT - Drop all other traffic"
add action=drop chain=forward comment="IPV6 FORWARD - Drop all traffic"
/ipv6 nd
set [ find default=yes ] disabled=yes
/system identity
set name=RTR-GW-01
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=none
/tool mac-server mac-winbox
set allowed-interface-list=none
/tool mac-server ping
set enabled=no


# dec/28/2026 00:40:01 by RouterOS 7.8
# software id =
#
/interface bridge
add comment="Core VLAN Bridge" dhcp-snooping=yes frame-types=admit-only-vlan-tagged name=BR-CORE pvid=999 vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="TRUNK - RTR-GW-01" disable-running-check=no
set [ find default-name=ether2 ] comment="ACCESS VLAN10 - DES9801" disable-running-check=no
set [ find default-name=ether3 ] comment="ACCESS VLAN10 - DES9802" disable-running-check=no
set [ find default-name=ether4 ] comment="ACCESS VLAN40 - LEX9150" disable-running-check=no
set [ find default-name=ether5 ] comment="ACCESS VLAN40 - LEX9151" disable-running-check=no
set [ find default-name=ether6 ] comment="ACCESS VLAN30 - SRV-DC-01 PRODUCTION" disable-running-check=no
set [ find default-name=ether7 ] comment="ACCESS VLAN50 - SRV-DC-01 BACKUP" disable-running-check=no
set [ find default-name=ether8 ] comment="ACCESS VLAN50 - NAS-BCK-01 BACKUP" disable-running-check=no
set [ find default-name=ether9 ] comment="ACCESS VLAN99 - NAS-BCK-01 MANAGEMENT" disable-running-check=no
set [ find default-name=ether10 ] comment="ACCESS VLAN99 - iDRAC" disable-running-check=no
set [ find default-name=ether11 ] comment="ACCESS VLAN99 - PC-ADMIN" disable-running-check=no
set [ find default-name=ether12 ] comment="HYBRID - AP-PARTER-01" disable-running-check=no
set [ find default-name=ether13 ] comment="HYBRID - AP-PIETRO-02" disable-running-check=no
set [ find default-name=ether14 ] comment="PARKING VLAN999 - UNUSED" disable-running-check=no disabled=yes
set [ find default-name=ether15 ] comment="PARKING VLAN999 - UNUSED" disable-running-check=no disabled=yes
set [ find default-name=ether16 ] comment="PARKING VLAN999 - UNUSED" disable-running-check=no disabled=yes
/interface vlan
add comment="Management Interface" interface=BR-CORE name=VLAN99-MGMT vlan-id=99
/disk
set slot1 slot=slot1
set slot2 slot=slot2
set slot3 slot=slot3
/interface list
add comment="Trusted Management Interfaces" name=MGMT
/interface wireless security-profiles
set [ find default=yes ] supplicant-identity=MikroTik
/port
set 0 name=serial0
/interface bridge port
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether2 pvid=10
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether3 pvid=10
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether6 pvid=30
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether4 pvid=40
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether5 pvid=40
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether7 pvid=50
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether8 pvid=50
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether9 pvid=99
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether10 pvid=99
add bpdu-guard=yes bridge=BR-CORE edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether11 pvid=99
add bridge=BR-CORE edge=no frame-types=admit-only-vlan-tagged interface=ether1 pvid=999 trusted=yes
add bridge=BR-CORE edge=no interface=ether12 pvid=99
add bridge=BR-CORE edge=no interface=ether13 pvid=99
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ip settings
set ip-forward=no
/ipv6 settings
set accept-redirects=no accept-router-advertisements=no forward=no
/interface bridge vlan
add bridge=BR-CORE comment="VLAN10 - STAFF" tagged=ether1,ether12,ether13 untagged=ether2,ether3 vlan-ids=10
add bridge=BR-CORE comment="VLAN20 - GUEST" tagged=ether1,ether12,ether13 vlan-ids=20
add bridge=BR-CORE comment="VLAN30 - SERVERS" tagged=ether1 untagged=ether6 vlan-ids=30
add bridge=BR-CORE comment="VLAN40 - PRINTERS" tagged=ether1 untagged=ether4,ether5 vlan-ids=40
add bridge=BR-CORE comment="VLAN50 - ISOLATED BACKUP" untagged=ether7,ether8 vlan-ids=50
add bridge=BR-CORE comment="VLAN99 - MANAGEMENT" tagged=BR-CORE,ether1 untagged=ether9,ether10,ether11,ether12,ether13 vlan-ids=99
/interface list member
add interface=VLAN99-MGMT list=MGMT
/ip address
add address=192.168.99.2/24 comment="SW-CORE-01 Management IP" interface=VLAN99-MGMT network=192.168.99.0
/ip dhcp-client
# DHCP client can not run on slave or passthrough interface!
add interface=ether1
/ip firewall address-list
add address=192.168.99.100 comment=PC-ADMIN list=ADMIN-HOSTS
add address=192.168.99.101 comment=PC-ADMIN-LOCAL list=ADMIN-HOSTS
/ip firewall filter
add action=accept chain=input comment="INPUT - Allow established and related" connection-state=established,related
add action=drop chain=input comment="INPUT - Drop invalid" connection-state=invalid
add action=accept chain=input comment="INPUT - Allow SSH from admins" dst-port=22 in-interface-list=MGMT protocol=tcp src-address-list=ADMIN-HOSTS
add action=accept chain=input comment="INPUT - Allow Winbox from admins" dst-port=8291 in-interface-list=MGMT protocol=tcp src-address-list=ADMIN-HOSTS
add action=accept chain=input comment="INPUT - Allow ICMP from MGMT" in-interface-list=MGMT protocol=icmp src-address=192.168.99.0/24
add action=accept chain=input comment="INPUT - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=192.168.99.0/24
add action=drop chain=input comment="INPUT - Drop all other traffic"
/ip route
add comment="Management Default Gateway" dst-address=0.0.0.0/0 gateway=192.168.99.1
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
add action=accept chain=input comment="IPV6 - Allow established and related" connection-state=established,related
add action=drop chain=input comment="IPV6 - Drop invalid" connection-state=invalid
add action=accept chain=input comment="IPV6 - Allow ICMPv6 from MGMT" in-interface-list=MGMT protocol=icmpv6
add action=accept chain=input comment="IPV6 - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=fe80::/10
add action=drop chain=input comment="IPV6 - Drop all other traffic"
/system identity
set name=SW-CORE-01
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=none
/tool mac-server mac-winbox
set allowed-interface-list=none
/tool mac-server ping
set enabled=no

# dec/28/2026 00:45:36 by RouterOS 7.8
# software id =
#
/interface bridge
add admin-mac=0C:CC:92:10:00:00 auto-mac=no comment="AP VLAN Bridge" dhcp-snooping=yes frame-types=admit-only-vlan-tagged name=BR-AP pvid=999 vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="HYBRID - SW-CORE-01 ether13"
set [ find default-name=ether2 ] comment="ACCESS VLAN10 - WLAN STAFF"
set [ find default-name=ether3 ] comment="ACCESS VLAN20 - WLAN GUEST"
/interface vlan
add comment="Management VLAN" interface=BR-AP name=VLAN99-MGMT vlan-id=99
/disk
set slot1 slot=slot1
set slot2 slot=slot2
set slot3 slot=slot3
/interface list
add comment="Management Interfaces" name=MGMT
/interface wireless security-profiles
set [ find default=yes ] supplicant-identity=MikroTik
/port
set 0 name=serial0
/interface bridge port
add bridge=BR-AP edge=no interface=ether1 pvid=99 trusted=yes
add bpdu-guard=yes bridge=BR-AP edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether2 pvid=10
add bpdu-guard=yes bridge=BR-AP edge=yes frame-types=admit-only-untagged-and-priority-tagged interface=ether3 pvid=20
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ip settings
set ip-forward=no send-redirects=no tcp-syncookies=yes
/ipv6 settings
set accept-redirects=no accept-router-advertisements=no forward=no
/interface bridge vlan
add bridge=BR-AP comment="VLAN10 - WLAN STAFF" tagged=ether1 untagged=ether2 vlan-ids=10
add bridge=BR-AP comment="VLAN20 - WLAN GUEST" tagged=ether1 untagged=ether3 vlan-ids=20
add bridge=BR-AP comment="VLAN99 - Management" tagged=BR-AP untagged=ether1 vlan-ids=99
/interface list member
add interface=VLAN99-MGMT list=MGMT
/ip address
add address=192.168.99.4/24 comment="AP-PIETRO-02 Management IP" interface=VLAN99-MGMT network=192.168.99.0
/ip dhcp-client
add disabled=yes interface=ether1
/ip firewall address-list
add address=192.168.99.100 comment=PC-ADMIN list=ADMIN-HOSTS
add address=192.168.99.101 comment=PC-ADMIN-LOCAL list=ADMIN-HOSTS
/ip firewall filter
add action=accept chain=input comment="INPUT - Allow established and related" connection-state=established,related
add action=drop chain=input comment="INPUT - Drop invalid" connection-state=invalid
add action=accept chain=input comment="INPUT - Allow SSH from admins" connection-state=new dst-port=22 in-interface-list=MGMT protocol=tcp src-address-list=ADMIN-HOSTS
add action=accept chain=input comment="INPUT - Allow Winbox from admins" connection-state=new dst-port=8291 in-interface-list=MGMT protocol=tcp src-address-list=ADMIN-HOSTS
add action=accept chain=input comment="INPUT - Allow ICMP from MGMT" in-interface-list=MGMT protocol=icmp src-address=192.168.99.0/24
add action=accept chain=input comment="INPUT - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=192.168.99.0/24
add action=drop chain=input comment="INPUT - Drop all other traffic"
/ip route
add comment="Management Default Gateway" distance=1 dst-address=0.0.0.0/0 gateway=192.168.99.1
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
add action=accept chain=input comment="INPUT6 - Allow established and related" connection-state=established,related
add action=drop chain=input comment="INPUT6 - Drop invalid" connection-state=invalid
add action=accept chain=input comment="INPUT6 - Allow ICMPv6 from MGMT" in-interface-list=MGMT protocol=icmpv6
add action=accept chain=input comment="INPUT6 - Allow MNDP from MGMT" dst-port=5678 in-interface-list=MGMT protocol=udp src-address=fe80::/10
add action=drop chain=input comment="INPUT6 - Drop all other traffic"
/ipv6 nd
set [ find default=yes ] disabled=yes
/system identity
set name=AP-PIETRO-02
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=none
/tool mac-server mac-winbox
set allowed-interface-list=none
/tool mac-server ping
set enabled=no

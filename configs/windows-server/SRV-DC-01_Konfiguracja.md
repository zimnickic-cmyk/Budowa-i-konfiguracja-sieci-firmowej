# SRV-DC-01 — dokumentacja konfiguracji Windows Server

**Projekt:** sieć firmowa w GNS3  
**System:** Microsoft Windows Server 2022 Standard (Server Core)  
**Data dokumentacji:** 28.12.2026  
**Wersja:** 1.0  
**Stan:** AD DS i DNS wdrożone; trwa weryfikacja końcowa po naprawie DNS.

## 1. Cel i zakres

Serwer SRV-DC-01 jest pierwszym kontrolerem domeny w nowym lesie Active Directory. Odpowiada za obsługę domeny `firma.test`, DNS i uwierzytelnianie domenowe. Docelowo ma również zapewnić usługi plikowe oraz realizację kopii zapasowych do NAS-BCK-01 w odizolowanej sieci BACKUP. Te ostatnie funkcje nie zostały jeszcze wdrożone.

Dokument obejmuje stan potwierdzony zrzutami ekranu i dotychczasowym przebiegiem konfiguracji. Polecenia mają charakter dokumentacyjny i odtworzeniowy; **nie należy wykonywać całego dokumentu jako skryptu na już działającym kontrolerze domeny**. Hasła administratora i DSRM nie są przechowywane w dokumentacji.

## 2. Parametry maszyny wirtualnej

| Parametr | Wartość |
|---|---|
| Nazwa hosta | SRV-DC-01 |
| FQDN | srv-dc-01.firma.test |
| Platforma | GNS3 / QEMU |
| System | Windows Server 2022 Standard, Server Core |
| vCPU | 2 |
| RAM | 2 GB |
| Dysk systemowy | ok. 58,6 GB (wirtualny dysk SATA) |
| Dostęp do konsoli | VNC |
| Karty sieciowe | 2: PRODUCTION, BACKUP |
| Zainstalowane role | AD-Domain-Services, DNS |
| Strefa czasowa | Central European Standard Time |

Zasoby VM są dostosowane do laboratorium. Nie stanowią rekomendowanego wymiarowania serwera produkcyjnego.

## 3. Topologia i adresacja

```text
                 RTR-GW-01
               VLAN 30: .30.1
                     |
                SW-CORE-01
                /         \
      VLAN 30 /           \ VLAN 50 — BACKUP (tylko L2)
       ether6              ether7           ether8
          |                   |                |
    PRODUCTION             BACKUP           NAS-BCK-01
    192.168.30.10      192.168.50.10      192.168.50.20
          +-------------------+
             SRV-DC-01
```

| Parametr | PRODUCTION | BACKUP |
|---|---|---|
| VLAN | 30 — SERVERS | 50 — BACKUP |
| Port SW-CORE-01 | ether6 (access) | ether7 (access) |
| InterfaceIndex | 5 | 7 |
| IPv4 | 192.168.30.10 | 192.168.50.10 |
| Maska | 255.255.255.0 (/24) | 255.255.255.0 (/24) |
| Brama domyślna | 192.168.30.1 | Brak |
| DHCP | Wyłączony | Wyłączony |
| DNS IPv4 | 192.168.30.10 | Brak |
| Rejestracja adresu w DNS | True | False |
| Przekazywanie pakietów | Wyłączone | Wyłączone |

Sieć VLAN 50 nie jest routowana i nie jest przenoszona na trunku do routera. NAS-BCK-01 ma osobny interfejs BACKUP 192.168.50.20/24 bez bramy oraz interfejs zarządzający 192.168.99.6/24.

### 3.1. Polecenia konfiguracyjne — stan docelowy interfejsów

Poniższe polecenia odzwierciedlają konfigurację końcową, a nie pełny zapis kolejności wszystkich wcześniejszych operacji. Polecenia New-NetIPAddress są przeznaczone do czystej instalacji z już nazwanymi interfejsami, bez istniejących kolidujących adresów.

```powershell
Set-NetIPInterface -InterfaceAlias "PRODUCTION","BACKUP" -AddressFamily IPv4 -Dhcp Disabled
New-NetIPAddress -InterfaceAlias "PRODUCTION" -IPAddress 192.168.30.10 -PrefixLength 24 -DefaultGateway 192.168.30.1
New-NetIPAddress -InterfaceAlias "BACKUP" -IPAddress 192.168.50.10 -PrefixLength 24
Set-NetIPInterface -InterfaceAlias "PRODUCTION","BACKUP" -AddressFamily IPv4 -Forwarding Disabled

Set-DnsClientServerAddress -InterfaceAlias "PRODUCTION" -ServerAddresses "192.168.30.10"
Set-DnsClient -InterfaceAlias "PRODUCTION" -RegisterThisConnectionsAddress $true
Set-DnsClient -InterfaceAlias "BACKUP" -RegisterThisConnectionsAddress $false
```

Końcowo lista serwerów DNS IPv4 interfejsu BACKUP jest pusta. Adres lokalnego DNS ustawiono na PRODUCTION dopiero po uruchomieniu i sprawdzeniu roli DNS.

### 3.2. Weryfikacja

```powershell
Get-NetAdapter
Get-NetIPConfiguration
Get-NetIPAddress -AddressFamily IPv4
Get-NetIPInterface -AddressFamily IPv4
Get-NetRoute -AddressFamily IPv4
Get-DnsClientServerAddress -AddressFamily IPv4
Get-DnsClient | Format-Table InterfaceAlias,RegisterThisConnectionsAddress
ping 192.168.50.20 -n 4
```

Potwierdzono poprawne adresy, brak bramy na BACKUP oraz połączenie z NAS: 4/4 odpowiedzi, 0% strat (ostatni test przed promocją: min. 1 ms, maks. 5 ms, średnio 2 ms).

## 4. Zapora i dostęp sieciowy

### 4.1. Windows Defender Firewall

W aktywnej polityce (ActiveStore) przed promocją potwierdzono:

| Profil | Enabled | DefaultInboundAction | DefaultOutboundAction |
|---|---|---|---|
| Domain | True | Block | Allow |
| Private | True | Block | Allow |
| Public | True | Block | Allow |

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore |
    Format-Table Name,Enabled,DefaultInboundAction,DefaultOutboundAction
```

Do diagnostyki od strony NAS dodano ograniczoną regułę przychodzącą ICMPv4:

| Parametr | Wartość |
|---|---|
| Name | ICMPv4-BACKUP-TEST |
| DisplayName | Allow ICMPv4 from NAS Backup |
| Interfejs | BACKUP |
| Adres lokalny | 192.168.50.10 |
| Adres zdalny | 192.168.50.20 |
| Protokół / typ | ICMPv4 / 8 (Echo Request) |
| Kierunek | Inbound |
| Akcja | Allow |
| Profile | Any |

Odpowiednik konfiguracyjny (nie dodawać ponownie istniejącej reguły):

```powershell
New-NetFirewallRule -Name "ICMPv4-BACKUP-TEST" `
    -DisplayName "Allow ICMPv4 from NAS Backup" `
    -Direction Inbound -Action Allow -Profile Any `
    -InterfaceAlias "BACKUP" -LocalAddress 192.168.50.10 `
    -RemoteAddress 192.168.50.20 -Protocol ICMPv4 -IcmpType 8
```

Po promocji konieczny jest ponowny audyt aktywnych reguł i profili, zwłaszcza reguł dodanych przez AD DS. Nie potwierdzono jeszcze ograniczenia wszystkich usług AD na interfejsie BACKUP. Samo wyłączenie rejestracji DNS na tym interfejsie nie blokuje dostępu do usług.

### 4.2. Polityka routera dla ruchu serwera

Poniższa tabela opisuje wcześniej wdrożoną politykę RTR-GW-01 dotyczącą kontrolera domeny (nie jest to eksport reguł zapory Windows).

| Źródło | Cel | Dopuszczone protokoły/porty |
|---|---|---|
| STAFF (VLAN 10) | 192.168.30.10 | TCP 53, 88, 135, 389, 445, 464, 636, 3268–3269, 49152–65535 |
| STAFF (VLAN 10) | 192.168.30.10 | UDP 53, 88, 123, 389, 464 |
| SERVERS (VLAN 30) | Internet | TCP 53, 80, 443; UDP 53, 123 |
| MGMT (VLAN 99) | 192.168.30.10 | TCP/UDP 53; uprawnione stanowiska administracyjne mają dodatkowy dostęp zgodny z regułami zarządzania |
| GUEST (VLAN 20) | sieci prywatne | Blokada |
| Sieci routowane | VLAN 50 | Brak routowania; ruch do VLAN 50 blokowany |

Nie potwierdzono jeszcze wszystkich portów AD z rzeczywistego klienta domenowego. Dopuszczenie portu na zaporze nie oznacza wdrożenia konkretnej usługi (np. LDAPS).

## 5. Synchronizacja czasu — konfiguracja przed promocją

W czasie przygotowania serwera używano tymczasowo publicznych resolverów DNS na PRODUCTION, a następnie ustawiono lokalny DNS. Usługę W32Time skonfigurowano do korzystania z zewnętrznego źródła `time.windows.com,0x8`.

```powershell
Set-Service W32Time -StartupType Automatic
w32tm /config /manualpeerlist:"time.windows.com,0x8" /syncfromflags:manual /update
Restart-Service W32Time
w32tm /resync /rediscover
w32tm /query /status
```

| Parametr ostatniego potwierdzonego testu przed promocją | Wynik |
|---|---|
| Synchronizacja | Success |
| Source | time.windows.com,0x8 |
| Stratum | 5 |
| Leap Indicator | 0 (no warning) |
| Last Successful Sync Time | 28.12.2026 12:32:58 |
| Poll Interval | 64 s |

Konfiguracja autorytatywnego źródła czasu dla kontrolera pełniącego rolę PDC Emulator pozostaje do weryfikacji i ewentualnego dostosowania po promocji. Nie potwierdzono jeszcze synchronizacji klientów domenowych.

## 6. Instalacja i konfiguracja DNS

### 6.1. Instalacja ról

```powershell
Install-WindowsFeature -Name AD-Domain-Services,DNS -IncludeManagementTools
Get-WindowsFeature AD-Domain-Services,DNS
```

Instalację ról oraz dostępność modułów ActiveDirectory, ADDSDeployment i DnsServer potwierdzono.

### 6.2. Ograniczenie adresów nasłuchiwania DNS

```powershell
dnscmd /resetlistenaddresses 192.168.30.10
Restart-Service DNS
Get-DnsServerSetting -All | Select-Object ListeningIPAddress
Get-NetUDPEndpoint -LocalPort 53 | Format-Table LocalAddress,LocalPort
Get-NetTCPConnection -LocalPort 53 -State Listen | Format-Table LocalAddress,LocalPort
```

| Adres | TCP 53 | UDP 53 |
|---|---|---|
| 192.168.30.10 | Nasłuch potwierdzony | Nasłuch potwierdzony |
| 127.0.0.1 | Nasłuch potwierdzony | Nasłuch potwierdzony |
| ::1 | Nasłuch potwierdzony | Nasłuch potwierdzony |
| 192.168.50.10 | Brak nasłuchu | Brak nasłuchu |

Powyższe gniazda sprawdzono przed promocją; po promocji potwierdzono ustawienie ListeningIPAddress = {192.168.30.10}, ale pełną listę gniazd należy ponownie sprawdzić. Ostrzeżenie dotyczące EnableRegistryBoot przy odczycie ustawień nie uniemożliwiło zweryfikowania adresu nasłuchiwania.

### 6.3. DNS Forwarders i klient DNS

```powershell
Set-DnsServerForwarder -IPAddress ("1.1.1.1","8.8.8.8") -UseRootHint $false
Get-DnsServerForwarder
Set-DnsClientServerAddress -InterfaceAlias "PRODUCTION" -ServerAddresses "192.168.30.10"
Get-DnsClientServerAddress -AddressFamily IPv4
```

| Parametr | Wartość potwierdzona przed promocją |
|---|---|
| Forwarders | 1.1.1.1, 8.8.8.8 |
| UseRootHint | False |
| Timeout | 3 s |
| EnableReordering | True |
| DNS klienta PRODUCTION | 192.168.30.10 |
| DNS klienta BACKUP | Brak (IPv4) |

Publiczne serwery DNS występują jako forwardery lokalnego DNS, nie jako alternatywne resolvery na karcie PRODUCTION kontrolera.

### 6.4. Testy przed promocją

```powershell
Resolve-DnsName example.com -Server 192.168.30.10 -Type A -DnsOnly -TcpOnly
Resolve-DnsName time.windows.com -Server 192.168.30.10 -DnsOnly
Resolve-DnsName example.com -Type A -DnsOnly
Resolve-DnsName time.windows.com -DnsOnly
```

Wszystkie powyższe zapytania zwróciły odpowiedzi. Potwierdzono także dostęp wychodzący HTTPS, DNS oraz NTP; osobny test HTTP/80 nie został wykonany. Zapytania bez -TcpOnly nie stanowią same w sobie dowodu użycia wyłącznie UDP.

## 7. Instalacja lasu i domeny Active Directory

### 7.1. Parametry domeny

| Parametr | Wartość |
|---|---|
| Forest root domain | firma.test |
| DNSRoot | firma.test |
| NetBIOS | FIRMA |
| ForestMode | Windows2016Forest |
| DomainMode | Windows2016Domain |
| DistinguishedName | DC=firma,DC=test |
| Kontroler domeny | SRV-DC-01.firma.test |
| Global Catalog | True |
| Read-only DC | False |
| AD Site | Default-First-Site-Name |
| Liczba kontrolerów | 1 (na podstawie dotychczasowego audytu) |

Nazwa firma.test została wybrana dla odizolowanego środowiska laboratoryjnego.

### 7.2. Test wymagań wstępnych

Faktycznie wykorzystane polecenie (po poprawieniu literówki w wartości logicznej):

```powershell
Test-ADDSForestInstallation -DomainName "firma.test" `
    -DomainNetbiosName "FIRMA" `
    -ForestMode WinThreshold -DomainMode WinThreshold `
    -InstallDns:$true -CreateDnsDelegation:$false -SkipAutoConfigureDns
```

Hasło DSRM podano interaktywnie. Wynik: Status Success, RebootRequired False. Pojawiły się ostrzeżenia dotyczące niezgodności ze słabymi algorytmami NT 4.0 oraz braku możliwości utworzenia delegacji w nadrzędnej strefie DNS. Nie zmieniano ustawień kryptograficznych ani publicznej strefy nadrzędnej.

### 7.3. Promocja

Polecenie historyczne, **nie wykonywać na istniejącym lesie**:

```powershell
Install-ADDSForest -DomainName "firma.test" `
    -DomainNetbiosName "FIRMA" `
    -ForestMode WinThreshold -DomainMode WinThreshold `
    -InstallDns:$true -CreateDnsDelegation:$false -SkipAutoConfigureDns
```

Po potwierdzeniu operacji serwer został ponownie uruchomiony. Logowanie jako `firma\administrator` i polecenia Get-ADDomain oraz Get-ADForest potwierdziły utworzenie domeny i lasu.

**Uwaga dotycząca odtworzenia:** użycie parametru -SkipAutoConfigureDns mogło przyczynić się do początkowego braku stref domenowych. Nie ustalono tego jednoznacznie. Nie należy traktować powyższego wywołania jako bezwarunkowo zalecanej procedury nowego wdrożenia.

### 7.4. Usługi oraz udziały systemowe

```powershell
whoami
Get-ADDomain
Get-ADForest
Get-ADDomainController -Filter * |
    Format-List HostName,IPv4Address,Domain,Forest,Site,IsGlobalCatalog,IsReadOnly,OperationMasterRoles
Get-Service ADWS,DFSR,DNS,KDC,Netlogon,NTDS,W32Time |
    Format-Table Name,Status,StartType
Get-SmbShare | Format-Table Name,Path,Description
```

| Usługa | Status po promocji | StartType |
|---|---|---|
| ADWS | Running | Automatic |
| DFSR | Running | Automatic |
| DNS | Running | Automatic |
| KDC | Running | Automatic |
| Netlogon | Running | Automatic |
| NTDS | Running | Automatic |
| W32Time | Running | Automatic |

Udziały systemowe obecne po promocji:

| Udział | Ścieżka |
|---|---|
| ADMIN$ | C:\Windows |
| C$ | C:\ |
| IPC$ | Udział IPC |
| NETLOGON | C:\Windows\SYSVOL\sysvol\firma.test\SCRIPTS |
| SYSVOL | C:\Windows\SYSVOL\sysvol |

### 7.5. Role FSMO — stan wstępny

Get-ADDomain i Get-ADForest wskazują SRV-DC-01.firma.test jako właściciela pięciu ról: Schema Master, Domain Naming Master, PDC Emulator, RID Master, Infrastructure Master. Jednocześnie wcześniejszy wynik Get-ADDomainController zawierał pustą listę OperationMasterRoles. Po naprawie DNS konieczne jest rozstrzygnięcie rozbieżności za pomocą netdom query fsmo. Nie wykonywano przejmowania ani transferu ról.

## 8. Diagnostyka i naprawa DNS po promocji

### 8.1. Zidentyfikowany problem

Pierwsze uruchomienie:

```powershell
dcdiag /test:Advertising /test:Services /test:SysVolCheck /test:NetLogons
```

Wynik: niezaliczony Connectivity z powodu niemożności rozwiązania nazwy GUID kontrolera w _msdcs.firma.test, następnie pominięcie właściwych testów. Zapytania o nazwę hosta i domeny zwracały DNS_ERROR_RCODE_NAME_ERROR. Nie był to dowód uszkodzenia bazy AD ani konieczności wyłączenia zapory.

Audyt:

```powershell
Get-DnsServerZone | Format-Table ZoneName,ZoneType,IsDsIntegrated,DynamicUpdate
Get-DnsServerDirectoryPartition
Get-Content C:\Windows\System32\Config\netlogon.dns
Get-ADObject -SearchBase "DC=DomainDnsZones,DC=firma,DC=test" -LDAPFilter "(objectClass=dnsZone)"
Get-ADObject -SearchBase "DC=ForestDnsZones,DC=firma,DC=test" -LDAPFilter "(objectClass=dnsZone)"
Get-ADObject -SearchBase "CN=System,DC=firma,DC=test" -LDAPFilter "(objectClass=dnsZone)"
Get-WinEvent -LogName "DNS Server" -MaxEvents 15 |
    Format-List TimeCreated,Id,LevelDisplayName,Message
```

Ustalenia:

- brak stref firma.test i _msdcs.firma.test w DNS i w sprawdzonych partycjach AD;
- partycje DomainDnsZones i ForestDnsZones istniały i zgłaszały DNS_DP_OKAY;
- Netlogon wygenerował plik z prawidłowymi rekordami przeznaczonymi do rejestracji;
- zdarzenie DNS 708 informowało o braku stref podczas inicjalizacji;
- zdarzenie 4013 wystąpiło przy rozruchu, przed uruchomieniem DNS;
- zdarzenia 4500 potwierdziły utworzenie obu partycji aplikacyjnych;
- nie wykazano trwałego błędu partycji AD.

### 8.2. Utworzenie brakujących stref

Odtworzenie wykonanej naprawy (tylko gdy strefy rzeczywiście nie istnieją):

```powershell
Add-DnsServerPrimaryZone -Name "firma.test" -ReplicationScope Domain -DynamicUpdate Secure
Add-DnsServerPrimaryZone -Name "_msdcs.firma.test" -ReplicationScope Forest -DynamicUpdate Secure
```

Delegacja _msdcs w strefie firma.test została następnie potwierdzona na zrzucie rekordów DNS. Nie należy tworzyć drugiej delegacji dla tej samej nazwy.

### 8.3. Rejestracja rekordów

```powershell
Clear-DnsClientCache
ipconfig /registerdns
Restart-Service Netlogon
Get-DnsServerResourceRecord -ZoneName "firma.test"
Get-DnsServerResourceRecord -ZoneName "_msdcs.firma.test"
```

Restart Netlogon wyświetlił ostrzeżenia o oczekiwaniu na start usługi, po czym powrócił do konsoli. Rekordy zostały zarejestrowane. Aktualny status usługi po naprawie wymaga osobnego potwierdzenia.

### 8.4. Stan stref po naprawie (potwierdzony)

| Strefa | ZoneType | IsDsIntegrated | DynamicUpdate |
|---|---|---|---|
| firma.test | Primary | True | Secure |
| _msdcs.firma.test | Primary | True | Secure |
| 0.in-addr.arpa | Primary | False | None |
| 127.in-addr.arpa | Primary | False | None |
| 255.in-addr.arpa | Primary | False | None |

| Partycja | State | Flags | ZoneCount |
|---|---|---|---|
| DomainDnsZones.firma.test | DNS_DP_OKAY | Enlisted Auto Domain | 2 |
| ForestDnsZones.firma.test | DNS_DP_OKAY | Enlisted Auto Forest | 1 |

Strefy odwrotne dla VLAN 30 / sieci klienckich nie zostały jeszcze skonfigurowane.

### 8.5. Kluczowe rekordy DNS po naprawie

Poniżej wybrane rekordy widoczne na dostarczonych zrzutach (nie pełny eksport stref).

| Nazwa FQDN | Typ | Wartość / cel |
|---|---|---|
| firma.test | A | 192.168.30.10 |
| firma.test | NS | srv-dc-01.firma.test. |
| _msdcs.firma.test | NS | srv-dc-01.firma.test. |
| srv-dc-01.firma.test | A | 192.168.30.10 |
| _ldap._tcp.firma.test | SRV | 0 100 389 srv-dc-01.firma.test. |
| _kerberos._tcp.firma.test | SRV | 0 100 88 srv-dc-01.firma.test. |
| _kerberos._udp.firma.test | SRV | 0 100 88 srv-dc-01.firma.test. |
| _kpasswd._tcp.firma.test | SRV | 0 100 464 srv-dc-01.firma.test. |
| _kpasswd._udp.firma.test | SRV | 0 100 464 srv-dc-01.firma.test. |
| DomainDnsZones.firma.test | A | 192.168.30.10 |
| ForestDnsZones.firma.test | A | 192.168.30.10 |
| _ldap._tcp.dc._msdcs.firma.test | SRV | 0 100 389 srv-dc-01.firma.test. |
| _kerberos._tcp.dc._msdcs.firma.test | SRV | 0 100 88 srv-dc-01.firma.test. |
| _ldap._tcp.pdc._msdcs.firma.test | SRV | 0 100 389 srv-dc-01.firma.test. |
| _ldap._tcp.gc._msdcs.firma.test | SRV | 0 100 3268 srv-dc-01.firma.test. |
| gc._msdcs.firma.test | A | 192.168.30.10 |
| d13dc429-fe62-46ab-9e7e-aa0923be13b4._msdcs.firma.test | CNAME | srv-dc-01.firma.test. |

W obu strefach istnieją również rekordy SOA, rekordy lokalizacji kontrolera dla Default-First-Site-Name oraz rekordy lokalizacyjne partycji aplikacyjnych. W pokazanych rekordach A nie występuje adres BACKUP 192.168.50.10.

### 8.6. Testy po naprawie — stan na dzień dokumentacji

| Test | Wynik |
|---|---|
| Resolve-DnsName srv-dc-01.firma.test -Type A | PASS — 192.168.30.10 |
| Obecność SRV _ldap._tcp.dc w strefie | PASS |
| Zapytanie SRV kontrolera | Do powtórzenia — wprowadzono _ldap_tcp zamiast _ldap._tcp |
| Obecność GUID CNAME w strefie | PASS |
| Rozwiązanie GUID CNAME przez DNS | Nie wykonano ponownego testu |
| DCDIAG po naprawie | Nie wykonano ponownego testu |
| FSMO: netdom query fsmo | Oczekuje na test |

Poprawne polecenia do wykonania w następnym kroku:

```powershell
Get-Service Netlogon
Clear-DnsClientCache
Resolve-DnsName "srv-dc-01.firma.test" -Type A -Server 192.168.30.10 -DnsOnly
Resolve-DnsName "_ldap._tcp.dc._msdcs.firma.test" -Type SRV -Server 192.168.30.10 -DnsOnly
Resolve-DnsName "d13dc429-fe62-46ab-9e7e-aa0923be13b4._msdcs.firma.test" -Type CNAME -Server 192.168.30.10 -DnsOnly
dcdiag /test:Advertising /test:Services /test:SysVolCheck /test:NetLogons
netdom query fsmo
```

Kryterium odbioru: usługa Netlogon Running, poprawny rekord A, SRV z portem 389 i celem srv-dc-01.firma.test, prawidłowa odpowiedź CNAME, zaliczone wszystkie testy DCDIAG (w tym Connectivity) oraz potwierdzenie pięciu ról FSMO.

## 9. Lista odbiorowa wdrożenia

| Obszar | Status |
|---|---|
| Instalacja Windows Server i konfiguracja VM | Zakończono |
| Adresacja PRODUCTION i BACKUP | Potwierdzono |
| Izolacja VLAN 50 w warstwie sieciowej | Potwierdzono w dotychczasowych testach sieci |
| Komunikacja SRV-DC-01 ↔ NAS-BCK-01 | Potwierdzono przed promocją |
| Instalacja AD DS i DNS | Zakończono |
| DNS Forwarders i ruch DNS do Internetu | Potwierdzono przed promocją |
| Lokalny DNS klienta i ograniczenie nasłuchu DNS | Potwierdzono ustawienia; gniazda po promocji do sprawdzenia |
| Utworzenie domeny firma.test | Zakończono |
| Usługi AD DS, SYSVOL, NETLOGON | Potwierdzono po promocji, przed naprawą DNS |
| Utworzenie i integracja stref DNS | Potwierdzono po naprawie |
| Rejestracja kluczowych rekordów DNS | Potwierdzono po naprawie |
| Audyt DCDIAG i FSMO | W toku |
| DNS Forwarders i rozwiązywanie zewnętrzne po promocji | Do ponownego testu |
| Audyt konfiguracji czasu PDC | Do wykonania |
| Audyt zapory oraz ekspozycji usług na BACKUP | Do wykonania |
| AD Sites/Subnets, OU, grupy, użytkownicy, GPO | Planowane |
| Dołączenie rzeczywistego klienta Windows do domeny | Planowane |
| Udziały plikowe dla użytkowników | Planowane |
| Backup domeny / System State do NAS i test odtworzenia | Planowane |

## 10. Dalsza kolejność prac

1. Dokończenie testów SRV, GUID CNAME, DCDIAG oraz FSMO według punktu 8.6.
2. Audyt DNS po promocji: nasłuch TCP/UDP 53, forwardery, rekordy obu stref, rejestracja rekordów kontrolera i brak adresów BACKUP.
3. Audyt i konfiguracja docelowego źródła czasu PDC Emulator; test synchronizacji.
4. Przegląd aktywnych reguł Windows Firewall i ekspozycji usług AD DS na obu interfejsach, bez osłabiania zapory.
5. Zaplanowanie struktury AD (Sites, Subnets, OU, grupy, konta, GPO) oraz wdrożenie pilotażowego klienta Windows.
6. Wdrożenie udziałów plikowych i kopii zapasowych, z testem przywracania.

## 11. Źródła i ograniczenia

Źródło: wyniki poleceń PowerShell, DCDIAG, DNS Server Event Log, W32Time oraz zrzuty ekranów przesłane podczas konfiguracji SRV-DC-01 w dniu 28.12.2026; wcześniejsze ustalenia projektu GNS3 dotyczące adresacji i polityki sieciowej.

Dokument jest ręcznie opracowanym zapisem dotychczasowej konfiguracji, nie automatycznym eksportem wszystkich ustawień Windows Server lub kopią zapasową AD. Polecenia odtworzeniowe odróżniono od komend historycznych i testów jeszcze niewykonanych. Nie zawiera haseł, skrótów haseł ani danych logowania innych niż nazwa konta użyta do potwierdzenia domeny. Nie uznano wdrożenia za odebrane do czasu pomyślnego zakończenia testów po naprawie DNS.

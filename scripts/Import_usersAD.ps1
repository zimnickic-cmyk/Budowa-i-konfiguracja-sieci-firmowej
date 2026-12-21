# Import wymaganego modułu AD
Import-Module ActiveDirectory

# Zmienne konfiguracyjne
$CsvPath = "C:\WMS_Scripts\nowi_pracownicy.csv"
$Domain = "DC=homelab,DC=local"
$BaseOU = "OU=WMS_Konta_Uzytkownikow,$Domain"
$DefaultPassword = ConvertTo-SecureString "WMS_Secr3t!" -AsPlainText -Force

Write-Host "Rozpoczynam import użytkowników z pliku: $CsvPath" -ForegroundColor Cyan

# Weryfikacja czy plik CSV istnieje
if (-Not (Test-Path $CsvPath)) {
    Write-Host "BŁĄD: Nie znaleziono pliku $CsvPath!" -ForegroundColor Red
    return
}

# Odczyt danych z pliku CSV
$UsersData = Import-Csv -Path $CsvPath -Delimiter ","

# Pętla tworząca każdego użytkownika
foreach ($User in $UsersData) {
    # Konstruowanie parametrów dla danego rekordu
    $UPN = "$($User.Login)@homelab.local"
    $UserPath = "OU=$($User.DepartmentOU),$BaseOU"
    $DisplayName = "$($User.FirstName) $($User.LastName)"
    
    try {
        # Tworzenie konta w Active Directory
        New-ADUser -Name $DisplayName `
                   -GivenName $User.FirstName `
                   -Surname $User.LastName `
                   -SamAccountName $User.Login `
                   -UserPrincipalName $UPN `
                   -Path $UserPath `
                   -Title $User.JobTitle `
                   -AccountPassword $DefaultPassword `
                   -Enabled $true `
                   -ChangePasswordAtLogon $true `
                   -ErrorAction Stop

        # Dodanie użytkownika do odpowiedniej grupy zabezpieczeń
        Add-ADGroupMember -Identity $User.SecurityGroup -Members $User.Login -ErrorAction Stop
        
        Write-Host "[SUKCES] Utworzono konto i przypisano grupę: $DisplayName ($($User.Login))" -ForegroundColor Green
        
    } catch {
        Write-Host "[BŁĄD] Przetwarzanie rekordu $DisplayName ($($User.Login)) nie powiodło się. Komunikat: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "Proces importu zakończony!" -ForegroundColor Yellow

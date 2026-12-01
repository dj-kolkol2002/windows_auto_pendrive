param(
    [ValidateRange(0, 99)]
    [int]$DiskId = 0,

    [ValidateRange(1, 99)]
    [int]$ImageIndex = 1,

    [string]$OutputPath = (Join-Path $PSScriptRoot 'build/autounattend.xml')
)

$ErrorActionPreference = 'Stop'

Write-Host "UWAGA: instalator wyczyści cały dysk nr $DiskId na komputerze docelowym." -ForegroundColor Yellow
Write-Host 'Sprawdź numer dysku i kopię zapasową. Operacji nie można cofnąć.' -ForegroundColor Yellow
$confirmation = Read-Host "Aby kontynuować, wpisz dokładnie ERASE DISK $DiskId"
if ($confirmation -cne "ERASE DISK $DiskId") {
    throw 'Nieprawidłowe potwierdzenie. Nie utworzono pliku odpowiedzi.'
}

if (Test-Path -LiteralPath $OutputPath) {
    throw "Plik już istnieje: $OutputPath. Usuń go ręcznie albo wskaż inną ścieżkę."
}

$accountName = Read-Host 'Nazwa lokalnego konta (litery, cyfry, kropka, podkreślenie lub myślnik)'
if ($accountName -notmatch '^[A-Za-z0-9._-]{1,20}$') {
    throw 'Nieprawidłowa nazwa konta.'
}

$securePassword = Read-Host 'Hasło lokalnego konta (minimum 12 znaków)' -AsSecureString
$securePasswordAgain = Read-Host 'Powtórz hasło' -AsSecureString

function ConvertTo-PlainText {
    param([Security.SecureString]$Value)

    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Value)
    try {
        [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
    }
}

$password = ConvertTo-PlainText $securePassword
$passwordAgain = ConvertTo-PlainText $securePasswordAgain
if ($password.Length -lt 12) {
    throw 'Hasło musi mieć co najmniej 12 znaków.'
}
if ($password -cne $passwordAgain) {
    throw 'Hasła nie są identyczne.'
}

$escapedAccountName = [System.Security.SecurityElement]::Escape($accountName)
$escapedPassword = [System.Security.SecurityElement]::Escape($password)
$template = @'
<?xml version="1.0" encoding="utf-8"?>
<unattend xmlns="urn:schemas-microsoft-com:unattend" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
  <settings pass="windowsPE">
    <component name="Microsoft-Windows-International-Core-WinPE" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <SetupUILanguage><UILanguage>pl-PL</UILanguage></SetupUILanguage>
      <InputLocale>pl-PL</InputLocale><SystemLocale>pl-PL</SystemLocale><UILanguage>pl-PL</UILanguage><UserLocale>pl-PL</UserLocale>
    </component>
    <component name="Microsoft-Windows-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <DiskConfiguration>
        <Disk wcm:action="add">
          <DiskID>__DISK_ID__</DiskID><WillWipeDisk>true</WillWipeDisk>
          <CreatePartitions>
            <CreatePartition wcm:action="add"><Order>1</Order><Type>EFI</Type><Size>100</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>2</Order><Type>MSR</Type><Size>16</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>3</Order><Type>Primary</Type><Extend>true</Extend></CreatePartition>
          </CreatePartitions>
          <ModifyPartitions>
            <ModifyPartition wcm:action="add"><Order>1</Order><PartitionID>1</PartitionID><Format>FAT32</Format><Label>System</Label></ModifyPartition>
            <ModifyPartition wcm:action="add"><Order>2</Order><PartitionID>3</PartitionID><Format>NTFS</Format><Label>Windows</Label><Letter>C</Letter></ModifyPartition>
          </ModifyPartitions>
        </Disk>
        <WillShowUI>OnError</WillShowUI>
      </DiskConfiguration>
      <ImageInstall>
        <OSImage>
          <InstallFrom><MetaData wcm:action="add"><Key>/IMAGE/INDEX</Key><Value>__IMAGE_INDEX__</Value></MetaData></InstallFrom>
          <InstallTo><DiskID>__DISK_ID__</DiskID><PartitionID>3</PartitionID></InstallTo>
          <WillShowUI>OnError</WillShowUI>
        </OSImage>
      </ImageInstall>
      <UserData><AcceptEula>true</AcceptEula></UserData>
    </component>
  </settings>
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <ComputerName>*</ComputerName><TimeZone>Central European Standard Time</TimeZone>
    </component>
  </settings>
  <settings pass="oobeSystem">
    <component name="Microsoft-Windows-International-Core" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <InputLocale>pl-PL</InputLocale><SystemLocale>pl-PL</SystemLocale><UILanguage>pl-PL</UILanguage><UserLocale>pl-PL</UserLocale>
    </component>
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <OOBE><HideEULAPage>true</HideEULAPage><HideLocalAccountScreen>true</HideLocalAccountScreen><HideOnlineAccountScreens>true</HideOnlineAccountScreens><HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE><ProtectYourPC>3</ProtectYourPC></OOBE>
      <UserAccounts>
        <LocalAccounts>
          <LocalAccount wcm:action="add"><Name>__ACCOUNT_NAME__</Name><Group>Administrators</Group><Password><Value>__PASSWORD__</Value><PlainText>true</PlainText></Password></LocalAccount>
        </LocalAccounts>
      </UserAccounts>
    </component>
  </settings>
</unattend>
'@

$xml = $template.Replace('__DISK_ID__', [string]$DiskId).
    Replace('__IMAGE_INDEX__', [string]$ImageIndex).
    Replace('__ACCOUNT_NAME__', $escapedAccountName).
    Replace('__PASSWORD__', $escapedPassword)
[xml]$validatedXml = $xml

$fullOutputPath = [IO.Path]::GetFullPath($OutputPath)
$outputDirectory = Split-Path -Parent $fullOutputPath
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
[IO.File]::WriteAllText($fullOutputPath, $xml, [Text.UTF8Encoding]::new($false))

Write-Host "Utworzono: $fullOutputPath" -ForegroundColor Green
Write-Warning 'Plik zawiera hasło w postaci jawnej. Chroń pendrive i usuń autounattend.xml po instalacji.'
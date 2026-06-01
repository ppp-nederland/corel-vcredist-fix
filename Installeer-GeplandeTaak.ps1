# ============================================================
# Installeer-GeplandeTaak.ps1
# Voer dit EENMALIG uit als Administrator
# Maakt een geplande taak aan die na elke Windows Update
# automatisch de Visual C++ Redistributable repareert
# ============================================================

# --- Controleer Administrator rechten ---
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "FOUT: Dit script moet als Administrator worden uitgevoerd." -ForegroundColor Red
    Write-Host "Klik met de rechtermuisknop op PowerShell en kies 'Als administrator uitvoeren'."
    Read-Host "Druk op Enter om af te sluiten"
    exit 1
}

# --- Instellingen ---
$ScriptNaam    = "Repair-VCRedist.ps1"
$InstallPad    = "C:\Tools\VCRedistRepair"
$ScriptPad     = "$InstallPad\$ScriptNaam"
$TaakNaam      = "VCRedist Repair na Windows Update"
$TaakMap       = "\Onderhoud"

# --- Kopieer het repair-script naar een vaste locatie ---
Write-Host "Installeren van repair-script naar $InstallPad..." -ForegroundColor Cyan

if (-not (Test-Path $InstallPad)) {
    New-Item -ItemType Directory -Path $InstallPad -Force | Out-Null
}

# Zoek Repair-VCRedist.ps1 naast dit script
$bronScript = Join-Path $PSScriptRoot $ScriptNaam
if (-not (Test-Path $bronScript)) {
    Write-Host "FOUT: $ScriptNaam niet gevonden naast dit script ($PSScriptRoot)." -ForegroundColor Red
    Write-Host "Zorg dat beide .ps1 bestanden in dezelfde map staan."
    Read-Host "Druk op Enter om af te sluiten"
    exit 1
}

Copy-Item -Path $bronScript -Destination $ScriptPad -Force
Write-Host "Script gekopieerd naar $ScriptPad" -ForegroundColor Green

# --- Verwijder bestaande taak als die al bestaat ---
$bestaandeTaak = Get-ScheduledTask -TaskName $TaakNaam -TaskPath $TaakMap -ErrorAction SilentlyContinue
if ($bestaandeTaak) {
    Unregister-ScheduledTask -TaskName $TaakNaam -TaskPath $TaakMap -Confirm:$false
    Write-Host "Bestaande taak verwijderd." -ForegroundColor Yellow
}

# --- Instellingen voor de taak ---
$instellingen = New-ScheduledTaskSettingsSet `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 15) `
    -MultipleInstances IgnoreNew `
    -RunOnlyIfNetworkAvailable `
    -StartWhenAvailable

# ---------------------------------------------------------------
# TAAK 1: Na Windows Update — altijd herinstalleren (-ForceInstall)
# Trigger: EventID 19 van WindowsUpdateClient (update succesvol)
# ---------------------------------------------------------------
$TaakNaamUpdate = "VCRedist Repair na Windows Update"

$CIMTriggerClass = Get-CimClass -ClassName MSFT_TaskEventTrigger `
    -Namespace "Root/Microsoft/Windows/TaskScheduler" -ErrorAction SilentlyContinue

if ($CIMTriggerClass) {
    $eventTrigger = New-CimInstance -CimClass $CIMTriggerClass -ClientOnly
    $eventTrigger.Subscription = @"
<QueryList>
  <Query Id="0" Path="System">
    <Select Path="System">
      *[System[Provider[@Name='Microsoft-Windows-WindowsUpdateClient'] and EventID=19]]
    </Select>
  </Query>
</QueryList>
"@
    $eventTrigger.Enabled = $true

    $actieUpdate = New-ScheduledTaskAction `
        -Execute "powershell.exe" `
        -Argument "-NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ScriptPad`" -ForceInstall"

    $bestaand = Get-ScheduledTask -TaskName $TaakNaamUpdate -TaskPath $TaakMap -ErrorAction SilentlyContinue
    if ($bestaand) {
        Unregister-ScheduledTask -TaskName $TaakNaamUpdate -TaskPath $TaakMap -Confirm:$false
        Write-Host "Bestaande update-taak verwijderd." -ForegroundColor Yellow
    }

    $taakUpdate = Register-ScheduledTask `
        -TaskName  $TaakNaamUpdate `
        -TaskPath  $TaakMap `
        -Action    $actieUpdate `
        -Trigger   $eventTrigger `
        -Settings  $instellingen `
        -RunLevel  Highest `
        -User      "SYSTEM" `
        -Force

    if ($taakUpdate) {
        Write-Host "Taak '$TaakNaamUpdate' aangemaakt." -ForegroundColor Green
    } else {
        Write-Host "FOUT: Update-taak kon niet worden aangemaakt." -ForegroundColor Red
    }
} else {
    Write-Host "WAARSCHUWING: Event trigger niet ondersteund op dit systeem. Update-taak overgeslagen." -ForegroundColor Yellow
}

# ---------------------------------------------------------------
# TAAK 2: Bij aanmelding — alleen controleren (geen ForceInstall)
# Trigger: AtLogOn — vangt gevallen op waar DLL volledig ontbreekt
# ---------------------------------------------------------------
$TaakNaamLogon = "VCRedist Check bij aanmelding"

$logonTrigger = New-ScheduledTaskTrigger -AtLogOn

$actieLogon = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ScriptPad`""

$bestaand = Get-ScheduledTask -TaskName $TaakNaamLogon -TaskPath $TaakMap -ErrorAction SilentlyContinue
if ($bestaand) {
    Unregister-ScheduledTask -TaskName $TaakNaamLogon -TaskPath $TaakMap -Confirm:$false
    Write-Host "Bestaande logon-taak verwijderd." -ForegroundColor Yellow
}

$taak = Register-ScheduledTask `
    -TaskName  $TaakNaamLogon `
    -TaskPath  $TaakMap `
    -Action    $actieLogon `
    -Trigger   $logonTrigger `
    -Settings  $instellingen `
    -RunLevel  Highest `
    -User      "SYSTEM" `
    -Force

if ($taak) {
    Write-Host ""
    Write-Host "=== Installatie geslaagd! ===" -ForegroundColor Green
    Write-Host "Taak '$TaakNaamLogon' aangemaakt in map '$TaakMap'."
    Write-Host "Na Windows Update: altijd herinstalleren (ForceInstall)."
    Write-Host "Bij aanmelding: alleen controleren als DLL ontbreekt."
    Write-Host "Logbestand: C:\ProgramData\VCRedistRepair\repair.log"
} else {
    Write-Host "FOUT: Logon-taak kon niet worden aangemaakt." -ForegroundColor Red
}

Read-Host "`nDruk op Enter om af te sluiten"

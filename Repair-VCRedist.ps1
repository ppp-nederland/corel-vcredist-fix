# ============================================================
# Repair-VCRedist.ps1
# Herinstalleert automatisch de Microsoft Visual C++ Redistributable
# Wordt uitgevoerd via een geplande taak na Windows Updates
# ============================================================

$LogFile = "$env:ProgramData\VCRedistRepair\repair.log"
$DownloadUrl64 = "https://aka.ms/vs/17/release/vc_redist.x64.exe"
$DownloadUrl86 = "https://aka.ms/vs/17/release/vc_redist.x86.exe"
$TempDir = "$env:TEMP\VCRedistRepair"

# Bepaal of dit script gestart is via de Windows Update event trigger of handmatig/bij logon.
# Bij een Windows Update event geeft Task Scheduler geen speciale parameter mee, maar we
# kunnen het onderscheiden via het argument dat meegegeven wordt aan het script.
# Gebruik: Repair-VCRedist.ps1 [-ForceInstall]
param(
    [switch]$ForceInstall
)

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] $Message"
    Write-Host $logEntry
    Add-Content -Path $LogFile -Value $logEntry -ErrorAction SilentlyContinue
}

# Zorg dat logmap bestaat
$logDir = Split-Path $LogFile
if (-not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

Write-Log "=== VCRedist Repair gestart (ForceInstall=$ForceInstall) ==="

# Bepaal of reparatie nodig is.
# Bij ForceInstall (Windows Update trigger) altijd herinstalleren — de DLL kan aanwezig
# zijn maar corrupt zijn na een update. Bij logon-trigger alleen controleren op ontbrekende DLL.
$needsRepair = $ForceInstall.IsPresent

if (-not $needsRepair) {
    $dllPath = "$env:SystemRoot\System32\MSVCP140.dll"
    if (-not (Test-Path $dllPath)) {
        Write-Log "MSVCP140.dll niet gevonden - reparatie nodig"
        $needsRepair = $true
    }

    try {
        Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" -ErrorAction Stop | Out-Null
    } catch {
        Write-Log "VC++ registry sleutel niet gevonden - reparatie nodig"
        $needsRepair = $true
    }
}

if (-not $needsRepair) {
    Write-Log "Geen reparatie nodig. Script afgesloten."
    exit 0
}

Write-Log "Reparatie/herinstallatie starten..."

# Maak tijdelijke map aan
if (-not (Test-Path $TempDir)) {
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null
}

# Download en installeer x64
Write-Log "Downloaden vc_redist.x64.exe..."
$installer64 = "$TempDir\vc_redist.x64.exe"
try {
    Invoke-WebRequest -Uri $DownloadUrl64 -OutFile $installer64 -UseBasicParsing
    Write-Log "Download x64 geslaagd"
    $result = Start-Process -FilePath $installer64 -ArgumentList "/install /quiet /norestart" -Wait -PassThru
    Write-Log "x64 installatie voltooid met exitcode: $($result.ExitCode)"
} catch {
    Write-Log "FOUT bij x64: $_"
}

# Download en installeer x86
Write-Log "Downloaden vc_redist.x86.exe..."
$installer86 = "$TempDir\vc_redist.x86.exe"
try {
    Invoke-WebRequest -Uri $DownloadUrl86 -OutFile $installer86 -UseBasicParsing
    Write-Log "Download x86 geslaagd"
    $result = Start-Process -FilePath $installer86 -ArgumentList "/install /quiet /norestart" -Wait -PassThru
    Write-Log "x86 installatie voltooid met exitcode: $($result.ExitCode)"
} catch {
    Write-Log "FOUT bij x86: $_"
}

# Opruimen
Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Log "=== VCRedist Repair voltooid ==="

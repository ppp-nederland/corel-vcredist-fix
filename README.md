# VCRedist Repair — CorelDRAW fix na Windows Update

## Probleem

Na een Windows Update kan CorelDRAW niet meer opstarten. Dit komt doordat Windows de
Microsoft Visual C++ Redistributable overschrijft of beschadigt tijdens het updateproces.
De DLL (`MSVCP140.dll`) is dan nog aanwezig maar niet meer bruikbaar.

## Oplossing

Een geplande taak die automatisch de Visual C++ Redistributable herinstalleert zodra
Windows een update heeft voltooid. Bij aanmelding wordt ook gecontroleerd of de DLL
aanwezig is, als extra vangnet.

---

## Bestanden

| Bestand | Omschrijving |
|---|---|
| `Installeer-VCRedistRepair.bat` | Dubbelklik-installer voor eindgebruiker/beheerder |
| `Installeer-GeplandeTaak.ps1` | Maakt de geplande taken aan op de pc |
| `Repair-VCRedist.ps1` | Het eigenlijke repair-script (draait automatisch) |

---

## Installeren op een pc

### Optie 1 — Handmatig (1 pc)

1. Zorg dat de pc verbinding heeft met de J-schijf
2. Kopieer `Installeer-VCRedistRepair.bat` naar de pc, of open hem direct via:
   ```
   J:\41) Automatisering\17) VCRedist fix\Installeer-VCRedistRepair.bat
   ```
3. Dubbelklik — het script vraagt automatisch om adminrechten en installeert alles

### Optie 2 — Remote via PowerShell (meerdere pc's)

Vereist: WinRM ingeschakeld op de doelmachines

```powershell
$pcs = @("PC-NAAM-1", "PC-NAAM-2", "PC-NAAM-3")

foreach ($pc in $pcs) {
    Invoke-Command -ComputerName $pc -ScriptBlock {
        & "J:\41) Automatisering\17) VCRedist fix\Installeer-GeplandeTaak.ps1"
    }
}
```

### Optie 3 — Via GPO

- Gebruik **Computer Configuration > Policies > Windows Settings > Scripts > Startup**
- Verwijs naar `Installeer-GeplandeTaak.ps1`
- Of gebruik **Preferences > Windows Settings > Files** om de bestanden te distribueren

---

## Wat er na installatie op de pc staat

Twee geplande taken in Task Scheduler onder de map `\Onderhoud`:

| Taak | Trigger | Gedrag |
|---|---|---|
| VCRedist Repair na Windows Update | Windows Update voltooid (EventID 19) | Herinstalleert altijd, zonder check |
| VCRedist Check bij aanmelding | Elke aanmelding | Installeert alleen als DLL ontbreekt |

Het repair-script wordt geïnstalleerd op: `C:\Tools\VCRedistRepair\Repair-VCRedist.ps1`

Logbestand: `C:\ProgramData\VCRedistRepair\repair.log`

---

## Bijwerken van de scripts

1. Pas de bestanden aan in `J:\41) Automatisering\17) VCRedist fix\`
2. Voer de installatie opnieuw uit op de betreffende pc's (zie opties hierboven)
3. De oude geplande taken worden automatisch overschreven tijdens herinstallatie

---

## Handmatige fix (noodoplossing)

Als CorelDRAW niet start en de geplande taak nog niet geïnstalleerd is:

1. Download de Visual C++ Redistributable handmatig:
   - x64: https://aka.ms/vs/17/release/vc_redist.x64.exe
   - x86: https://aka.ms/vs/17/release/vc_redist.x86.exe
2. Voer beide installers uit als administrator
3. Herstart de pc

---

## Beheerd door

IT — vragen of problemen melden bij de systeembeheerder.

@echo off
:: ============================================================
:: Installeer VCRedist Repair - Dubbelklik om te installeren
:: Haalt bestanden op van de gedeelde server en installeert lokaal
:: ============================================================

:: Controleer of we al als administrator draaien
net session >nul 2>&1
if %errorlevel% == 0 goto :admin

:: Nog geen admin - herstart als administrator
echo Administratorrechten vereist. Even wachten...
powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b

:admin

echo.
echo ============================================
echo   VCRedist Repair - Installatie
echo ============================================
echo.

:: Serverpad met de bronbestanden
set SERVERPAD=J:\41) Automatisering\17) VCRedist fix

:: Tijdelijke lokale map om bestanden naartoe te kopieren
set LOKAALPAD=%TEMP%\VCRedistInstall

:: Controleer of de server bereikbaar is
if not exist "%SERVERPAD%" (
    echo FOUT: Servermap niet bereikbaar:
    echo %SERVERPAD%
    echo.
    echo Controleer of je verbinding hebt met het netwerk
    echo en de J-schijf beschikbaar is.
    echo.
    pause
    exit /b 1
)

:: Maak tijdelijke lokale map aan
if not exist "%LOKAALPAD%" mkdir "%LOKAALPAD%"

:: Kopieer de benodigde bestanden van de server naar lokaal
echo Bestanden ophalen van server...
copy /Y "%SERVERPAD%\Installeer-GeplandeTaak.ps1" "%LOKAALPAD%\" >nul
copy /Y "%SERVERPAD%\Repair-VCRedist.ps1" "%LOKAALPAD%\" >nul

if %errorlevel% neq 0 (
    echo FOUT: Bestanden konden niet worden gekopieerd van de server.
    echo.
    pause
    exit /b 1
)

echo Bestanden opgehaald. Installatie starten...
echo.

:: Voer het PowerShell installatiescript uit vanuit de lokale map
powershell.exe -NonInteractive -ExecutionPolicy Bypass -File "%LOKAALPAD%\Installeer-GeplandeTaak.ps1"

if %errorlevel% == 0 (
    echo.
    echo ============================================
    echo   Installatie geslaagd!
    echo   CorelDraw wordt voortaan automatisch
    echo   gerepareerd na Windows Updates.
    echo ============================================
) else (
    echo.
    echo FOUT: Installatie mislukt. Neem contact op
    echo met de systeembeheerder.
)

:: Tijdelijke bestanden opruimen
rmdir /S /Q "%LOKAALPAD%" >nul 2>&1

echo.
pause

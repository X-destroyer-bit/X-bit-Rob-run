@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Kazei - Full Cleaner ^& Verification Suite
color 0B

:: ===== CONFIGURATION =====
set "CLEAN_GAME_FOLDERS=1"
set "CLEAN_REGISTRY=1"
set "CLEAN_SRUM=1"
set "CLEAN_AMCACHE=1"
set "CLEAN_SHIMCACHE=1"
set "CLEAN_USN=1"
set "CLEAN_DUMPS=1"
set "CLEAN_ETW=1"
set "CLEAN_TRACES=1"
set "RANDOMIZE_MAC_AND_IP=1"
set "GENERATE_REPORT=1"
set "VALIDATE_STEAM=1"
:: =========================

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Requesting administrator privileges...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 1
)

set "DEBUG_LOG=%USERPROFILE%\Desktop\KAZEI_CLEANER_DEBUG.log"
echo Kazei cleaner started at %DATE% %TIME% > "%DEBUG_LOG%"

echo ============================================================
echo    K A Z E I   -   FULL SYSTEM CLEANER ^& VERIFY SUITE
echo ============================================================
echo.
echo This will remove tracking data, reset the network stack and
echo randomize your MAC address. A reboot is recommended after.
echo.

echo === 1. Closing tracked apps and removing local tracking data ===
echo [Step 1] Start >> "%DEBUG_LOG%"
taskkill /f /im "ROB RUN.exe" >nul 2>&1
taskkill /f /im "ROBRUN.exe" >nul 2>&1

set "SENTRY_DIR=%USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\Sentry"
if exist "%SENTRY_DIR%" (
    echo [*] Cleaning Sentry folder: "%SENTRY_DIR%"
    del /f /s /q "%SENTRY_DIR%\*" >nul 2>&1
    for /d %%D in ("%SENTRY_DIR%\*") do if exist "%%~D" rmdir /s /q "%%~D" >nul 2>&1
) else (
    echo [*] Sentry folder not found or already clean.
)

set "LOCAL_PREFS=%USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\player_prefs"
if exist "%LOCAL_PREFS%" (
    echo [*] Removing local player_prefs: "%LOCAL_PREFS%"
    del /f /q "%LOCAL_PREFS%" >nul 2>&1
    rmdir /s /q "%LOCAL_PREFS%" >nul 2>&1
)

set "STEAM_PATH="
for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do set "STEAM_PATH=%%B"
if defined STEAM_PATH set "STEAM_PATH=%STEAM_PATH:/=\%"

if defined STEAM_PATH (
    if exist "%STEAM_PATH%\userdata" (
        for /d %%U in ("%STEAM_PATH%\userdata\*") do (
            if exist "%%~U" (
                for /d %%A in ("%%~U\*") do (
                    if exist "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" (
                        echo [*] Removing Steam Cloud cache player_prefs: "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs"
                        del /f /q "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" >nul 2>&1
                        rmdir /s /q "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" >nul 2>&1
                    )
                )
            )
        )
    )
)

set "PF86_STEAM=%ProgramFiles(x86)%\Steam"
if exist "%PF86_STEAM%\userdata" (
    for /d %%U in ("%PF86_STEAM%\userdata\*") do (
        if exist "%%~U" (
            for /d %%A in ("%%~U\*") do (
                if exist "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" (
                    echo [*] Removing Steam Cloud cache player_prefs: "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs"
                    del /f /q "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" >nul 2>&1
                    rmdir /s /q "%%~A\ac\WinAppDataLocalLow\Kefir\player_prefs" >nul 2>&1
                )
            )
        )
    )
)

if not "%CLEAN_GAME_FOLDERS%"=="1" goto :skip_game_folders
echo [*] Searching for game installation directory...
set "GAME_DIR="

if defined STEAM_PATH (
    if exist "!STEAM_PATH!\steamapps\common\Rob Run" set "GAME_DIR=!STEAM_PATH!\steamapps\common\Rob Run"
)

if not defined GAME_DIR (
    if exist "%PF86_STEAM%\steamapps\common\Rob Run" set "GAME_DIR=%PF86_STEAM%\steamapps\common\Rob Run"
)

if not defined GAME_DIR if defined STEAM_PATH if exist "!STEAM_PATH!\steamapps\libraryfolders.vdf" (
    for /f "tokens=1,* delims=	 " %%K in ('findstr /i "\"path\"" "!STEAM_PATH!\steamapps\libraryfolders.vdf" 2^>nul') do (
        set "RAW_VAL=%%~L"
        set "RAW_VAL=!RAW_VAL:"=!"
        set "RAW_VAL=!RAW_VAL:\\=\!"
        if not defined GAME_DIR if exist "!RAW_VAL!\steamapps\common\Rob Run" set "GAME_DIR=!RAW_VAL!\steamapps\common\Rob Run"
    )
)

if not defined GAME_DIR (
    for %%D in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
        if not defined GAME_DIR if exist "%%D:\SteamLibrary\steamapps\common\Rob Run" set "GAME_DIR=%%D:\SteamLibrary\steamapps\common\Rob Run"
        if not defined GAME_DIR if exist "%%D:\Steam\steamapps\common\Rob Run" set "GAME_DIR=%%D:\Steam\steamapps\common\Rob Run"
    )
)

if defined GAME_DIR (
    echo [*] Found game directory: "!GAME_DIR!"
    for %%F in ("ROB RUN_Data" "EasyAntiCheat" "logs") do (
        if exist "!GAME_DIR!\%%~F" (
            echo     - Removing "!GAME_DIR!\%%~F"...
            rmdir /s /q "!GAME_DIR!\%%~F" >nul 2>&1
        ) else (
            echo     - Already absent: %%~F
        )
    )
) else (
    echo [!] WARNING: Could not locate steamapps\common\Rob Run automatically.
)
:skip_game_folders

for %%B in ("%AppData%" "%LocalAppData%" "%LocalAppData%Low" "%ProgramData%") do (
    if exist "%%~B" (
        for /d %%R in ("%%~B\*ROBRUN*") do if exist "%%~R" rmdir /s /q "%%~R" >nul 2>&1
    )
)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce" /va /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce" /va /f >nul 2>&1
schtasks /delete /tn "KazeiRestoreOnce" /f >nul 2>&1
echo [Step 1] Done >> "%DEBUG_LOG%"

echo === 2. Cleaning Temp, Prefetch, Recent, and Thumbcache ===
echo [Step 2] Start >> "%DEBUG_LOG%"
for %%D in ("%TEMP%" "%SystemRoot%\Temp") do (
    if exist "%%~D" (
        del /f /s /q "%%~D\*" >nul 2>&1
        for /d %%P in ("%%~D\*") do if exist "%%~P" rmdir /s /q "%%~P" >nul 2>&1
    )
)

if exist "%SystemRoot%\Prefetch" del /f /s /q "%SystemRoot%\Prefetch\*" >nul 2>&1

for %%P in ("%APPDATA%\Microsoft\Windows\Recent" "%APPDATA%\Microsoft\Windows\Recent\AutomaticDestinations" "%APPDATA%\Microsoft\Windows\Recent\CustomDestinations") do (
    if exist "%%~P" (
        del /f /s /q "%%~P\*" >nul 2>&1
        for /d %%D in ("%%~P\*") do if exist "%%~D" rd /s /q "%%~D" >nul 2>&1
    )
)
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU" /f >nul 2>&1

powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue" >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt" (
    del /f /q "%APPDATA%\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt" >nul 2>&1
)

taskkill /f /im explorer.exe >nul 2>&1
if exist "%LOCALAPPDATA%\Microsoft\Windows\Explorer" (
    del /f /q "%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db" >nul 2>&1
    del /f /q "%LOCALAPPDATA%\Microsoft\Windows\Explorer\iconcache_*.db" >nul 2>&1
)
start explorer.exe

echo [*] Clearing browser caches...
del /q /f /s "%USERPROFILE%\AppData\Local\Google\Chrome\User Data\Default\Cache\*" >nul 2>&1
del /q /f /s "%USERPROFILE%\AppData\Local\Microsoft\Edge\User Data\Default\Cache\*" >nul 2>&1
del /q /f /s "%USERPROFILE%\AppData\Roaming\Mozilla\Firefox\Profiles\*\cache2\*" >nul 2>&1
echo [Step 2] Done >> "%DEBUG_LOG%"

echo === 3. Clearing Event Logs and WER ===
echo [Step 3] Start >> "%DEBUG_LOG%"
for /f "tokens=*" %%G in ('wevtutil el 2^>nul') do wevtutil cl "%%G" >nul 2>&1

for %%P in ("C:\ProgramData\Microsoft\Windows\WER\ReportQueue" "C:\ProgramData\Microsoft\Windows\WER\ReportArchive" "%LocalAppData%\Microsoft\Windows\WER") do (
    if exist "%%~P" (
        del /f /s /q "%%~P\*" >nul 2>&1
        for /d %%S in ("%%~P\*") do if exist "%%~S" rd /s /q "%%~S" >nul 2>&1
    )
)
echo [Step 3] Done >> "%DEBUG_LOG%"

echo === 4. Cleaning SRUM, Amcache, Shimcache, USN, Dumps, ETW and Extended Traces ===
echo [Step 4] Stopping services >> "%DEBUG_LOG%"
sc stop DusmSvc >nul 2>&1
sc stop "InventorySvc" >nul 2>&1
sc stop bam >nul 2>&1
sc stop dam >nul 2>&1
net stop DiagTrack >nul 2>&1
net stop dps >nul 2>&1
net stop WdiServiceHost >nul 2>&1
net stop PcaSvc >nul 2>&1
net stop DoSvc >nul 2>&1
timeout /t 2 /nobreak >nul

if not "%CLEAN_SRUM%"=="1" goto :skip_srum
echo [Step 4] SRUM >> "%DEBUG_LOG%"
echo [*] Removing SRUM database...
if exist "%SystemRoot%\System32\sru" del /f /s /q "%SystemRoot%\System32\sru\*" >nul 2>&1
:skip_srum

if not "%CLEAN_AMCACHE%"=="1" goto :skip_amcache
echo [Step 4] Amcache >> "%DEBUG_LOG%"
echo [*] Removing Amcache and RecentFileCache...
if exist "%SystemRoot%\AppCompat\Programs" (
    del /f /q "%SystemRoot%\AppCompat\Programs\Amcache.hve*" >nul 2>&1
    del /f /q "%SystemRoot%\AppCompat\Programs\RecentFileCache.bcf" >nul 2>&1
)
:skip_amcache

if not "%CLEAN_SHIMCACHE%"=="1" goto :skip_shimcache
echo [Step 4] Shimcache >> "%DEBUG_LOG%"
echo [*] Clearing Shimcache (AppCompatCache)...
reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\AppCompatCache" /f >nul 2>&1
:skip_shimcache

if not "%CLEAN_USN%"=="1" goto :skip_usn
echo [Step 4] USN >> "%DEBUG_LOG%"
echo [*] Deleting USN journal (C:)...
fsutil usn deletejournal /d C: >nul 2>&1
:skip_usn

if not "%CLEAN_DUMPS%"=="1" goto :skip_dumps
echo [Step 4] Dumps >> "%DEBUG_LOG%"
echo [*] Removing crash/minidumps...
if exist "%SystemRoot%\MEMORY.DMP" del /f /q "%SystemRoot%\MEMORY.DMP" >nul 2>&1
if exist "%SystemRoot%\Minidump" del /f /s /q "%SystemRoot%\Minidump\*" >nul 2>&1
if exist "%SystemRoot%\LiveKernelReports" del /f /s /q "%SystemRoot%\LiveKernelReports\*.dmp" >nul 2>&1
if exist "%LOCALAPPDATA%\CrashDumps" del /f /s /q "%LOCALAPPDATA%\CrashDumps\*" >nul 2>&1
:skip_dumps

if not "%CLEAN_ETW%"=="1" goto :skip_etw
echo [Step 4] ETW >> "%DEBUG_LOG%"
echo [*] Removing ETW trace files...
if exist "%SystemRoot%\System32\LogFiles\WMI" del /f /s /q "%SystemRoot%\System32\LogFiles\WMI\*" >nul 2>&1
if exist "%SystemRoot%\System32\LogFiles" del /f /s /q "%SystemRoot%\System32\LogFiles\*.etl" >nul 2>&1
if exist "%TEMP%" del /f /q "%TEMP%\*.etl" >nul 2>&1
:skip_etw

if not "%CLEAN_TRACES%"=="1" goto :skip_traces
echo [Step 4] Extended Traces >> "%DEBUG_LOG%"
echo [*] Cleaning extended execution, shell, PCA, BAM/DAM and diagnostic traces...
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Compatibility Assistant\Store" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Compatibility Assistant\Store" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /f >nul 2>&1
if exist "%SystemRoot%\appcompat\pca" (
    del /f /q "%SystemRoot%\appcompat\pca\PcaAppLaunchDic.txt" >nul 2>&1
    del /f /q "%SystemRoot%\appcompat\pca\PcaGeneralDb*.txt" >nul 2>&1
)

reg delete "HKLM\SYSTEM\CurrentControlSet\Services\bam\State\UserSettings" /f >nul 2>&1
reg delete "HKLM\SYSTEM\CurrentControlSet\Services\dam\State\UserSettings" /f >nul 2>&1

reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\LastVisitedPidlMRU" /f >nul 2>&1
reg delete "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\BagMRU" /f >nul 2>&1
reg delete "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags" /f >nul 2>&1

if exist "%SystemRoot%\SoftwareDistribution\DeliveryOptimization\Logs" del /f /s /q "%SystemRoot%\SoftwareDistribution\DeliveryOptimization\Logs\*" >nul 2>&1
if exist "%ProgramData%\Microsoft\Network\Downloader" del /f /s /q "%ProgramData%\Microsoft\Network\Downloader\*" >nul 2>&1
if exist "%SystemRoot%\Logs\CBS" del /f /s /q "%SystemRoot%\Logs\CBS\*" >nul 2>&1
if exist "%SystemRoot%\Logs\DISM" del /f /s /q "%SystemRoot%\Logs\DISM\*" >nul 2>&1
if exist "%SystemRoot%\Panther" del /f /s /q "%SystemRoot%\Panther\*.log" >nul 2>&1
if exist "%LocalAppData%\ConnectedDevicesPlatform" (
    del /f /s /q "%LocalAppData%\ConnectedDevicesPlatform\*" >nul 2>&1
    for /d %%C in ("%LocalAppData%\ConnectedDevicesPlatform\*") do if exist "%%~C" rmdir /s /q "%%~C" >nul 2>&1
)
:skip_traces

echo [Step 4] Starting services >> "%DEBUG_LOG%"
sc start DusmSvc >nul 2>&1
sc start "InventorySvc" >nul 2>&1
sc start bam >nul 2>&1
sc start dam >nul 2>&1
net start DiagTrack >nul 2>&1
net start dps >nul 2>&1
net start PcaSvc >nul 2>&1
net start DoSvc >nul 2>&1
echo [Step 4] Done >> "%DEBUG_LOG%"

echo === 5. Disabling Fast Startup and Steam Cloud ===
echo [Step 5] Start >> "%DEBUG_LOG%"
powercfg /h off >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power" /v HiberbootEnabled /t REG_DWORD /d 0 /f >nul 2>&1

if defined STEAM_PATH (
    if exist "%STEAM_PATH%\userdata" (
        for /r "%STEAM_PATH%\userdata" %%F in (localconfig.vdf) do (
            if exist "%%~F" (
                powershell -NoProfile -Command "(Get-Content -Raw '%%~F') -replace '\"EnableCloud\"\s*\"1\"', '\"EnableCloud\"\t\t\"0\"' | Set-Content -NoNewline '%%~F'" >nul 2>&1
            )
        )
    )
)
echo [Step 5] Done >> "%DEBUG_LOG%"

echo === 6. Randomizing MAC, Resetting Network Stack, DNS and ARP ===
echo [Step 6] Start >> "%DEBUG_LOG%"
if not "%RANDOMIZE_MAC_AND_IP%"=="1" goto :skip_mac_ip
echo [*] Generating random MAC address and applying to active adapter...
powershell -NoProfile -Command ^
  "$rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider; " ^
  "$bytes = New-Object byte[] 6; $rng.GetBytes($bytes); " ^
  "$secondNibbles = @('2','6','A','E'); " ^
  "$firstByteHex = ('{0:X2}' -f $bytes[0]).Substring(0,1) + ($secondNibbles | Get-Random); " ^
  "$restHex = -join ($bytes[1..5] | ForEach-Object { '{0:X2}' -f $_ }); " ^
  "$newMac = $firstByteHex + $restHex; " ^
  "$adapters = Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' }; " ^
  "if (-not $adapters) { $adapters = Get-NetAdapter -Physical | Select-Object -First 1 }; " ^
  "foreach ($nic in $adapters) { " ^
  "  $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'; " ^
  "  Get-ChildItem $classKey -ErrorAction SilentlyContinue | ForEach-Object { " ^
  "    if ($_.GetValue('NetCfgInstanceId') -eq $nic.InterfaceGuid) { " ^
  "      Set-ItemProperty -Path $_.PsPath -Name 'NetworkAddress' -Value $newMac -ErrorAction SilentlyContinue " ^
  "    } " ^
  "  }; " ^
  "  Disable-NetAdapter -Name $nic.Name -Confirm:$false -ErrorAction SilentlyContinue; " ^
  "  Start-Sleep -Seconds 2; " ^
  "  Enable-NetAdapter -Name $nic.Name -Confirm:$false -ErrorAction SilentlyContinue; " ^
  "  Write-Host ('    - ' + $nic.Name + ' -> New MAC: ' + $newMac); " ^
  "}"
timeout /t 3 /nobreak >nul
echo [*] Releasing and renewing local IPv4/IPv6 leases...
ipconfig /release >nul 2>&1
ipconfig /release6 >nul 2>&1
timeout /t 1 /nobreak >nul
ipconfig /renew >nul 2>&1
ipconfig /renew6 >nul 2>&1
:skip_mac_ip

ipconfig /flushdns >nul 2>&1
arp -d * >nul 2>&1
netsh winsock reset >nul 2>&1
netsh winsock reset catalog >nul 2>&1
netsh int ip reset >nul 2>&1
netsh advfirewall reset >nul 2>&1
netsh int reset all >nul 2>&1
netsh int ipv4 reset >nul 2>&1
netsh int ipv6 reset >nul 2>&1

echo [*] Restarting network adapters...
WMIC PATH WIN32_NETWORKADAPTER WHERE PHYSICALADAPTER=TRUE CALL DISABLE >nul 2>&1
timeout /t 2 /nobreak >nul
WMIC PATH WIN32_NETWORKADAPTER WHERE PHYSICALADAPTER=TRUE CALL ENABLE >nul 2>&1

echo [*] Restarting Windows Management service...
net stop winmgmt /y >nul 2>&1
net start winmgmt >nul 2>&1
echo [Step 6] Done >> "%DEBUG_LOG%"

if not "%GENERATE_REPORT%"=="1" goto :skip_report
echo === 7. Generating verification report (KAZEI_REPORT.txt) ===
echo [Step 7] Start >> "%DEBUG_LOG%"
set "LOG=%USERPROFILE%\Desktop\KAZEI_REPORT.txt"
echo KAZEI VERIFY_CLEAN - %DATE% %TIME% > "%LOG%"
echo ============================================================ >> "%LOG%"

echo. >> "%LOG%"
echo [NETWORK / IP / MAC] >> "%LOG%"
ipconfig /all | findstr /i "Description Physical Address IPv4 Address DHCP Server" >> "%LOG%" 2>nul

echo. >> "%LOG%"
echo [PROCESSUS] >> "%LOG%"
tasklist /FI "IMAGENAME eq python.exe" 2>nul | find /I "python.exe" >nul && echo [DANGER] python.exe running >> "%LOG%" || echo [OK] python.exe absent >> "%LOG%"
tasklist /FI "IMAGENAME eq wildrig.exe" 2>nul | find /I "wildrig.exe" >nul && echo [DANGER] wildrig.exe running >> "%LOG%" || echo [OK] wildrig.exe absent >> "%LOG%"
tasklist /FI "IMAGENAME eq SystemInterrupts.exe" 2>nul | find /I "SystemInterrupts.exe" >nul && echo [DANGER] SystemInterrupts.exe running >> "%LOG%" || echo [OK] SystemInterrupts.exe absent >> "%LOG%"

echo. >> "%LOG%"
echo [DOSSIERS] >> "%LOG%"
if exist "%LOCALAPPDATA%\Microsoft\Windows\IManagementEngine" (echo [DANGER] IManagementEngine PRESENT >> "%LOG%") else (echo [OK] IManagementEngine removed >> "%LOG%")
if exist "%TEMP%\wildrig" (echo [DANGER] wildrig PRESENT >> "%LOG%") else (echo [OK] wildrig removed >> "%LOG%")
if exist "%TEMP%\z33d4532k6" (echo [DANGER] z33d4532k6 PRESENT >> "%LOG%") else (echo [OK] z33d4532k6 removed >> "%LOG%")
if exist "%USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\Sentry\*" (echo [WARNING] Files still present in ROB RUN\Sentry >> "%LOG%") else (echo [OK] ROB RUN\Sentry folder empty >> "%LOG%")
if exist "%USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\player_prefs" (echo [WARNING] Local player_prefs still present >> "%LOG%") else (echo [OK] Local player_prefs removed >> "%LOG%")
if defined GAME_DIR (
    if exist "!GAME_DIR!\ROB RUN_Data" (echo [WARNING] ROB RUN_Data still present >> "%LOG%") else (echo [OK] ROB RUN_Data removed >> "%LOG%")
    if exist "!GAME_DIR!\EasyAntiCheat" (echo [WARNING] EasyAntiCheat still present >> "%LOG%") else (echo [OK] EasyAntiCheat removed >> "%LOG%")
    if exist "!GAME_DIR!\logs" (echo [WARNING] Game logs folder still present >> "%LOG%") else (echo [OK] Game logs folder removed >> "%LOG%")
)

echo. >> "%LOG%"
echo [TEMP FILES] >> "%LOG%"
if exist "%TEMP%\SystemInterrupts.exe" (echo [DANGER] SystemInterrupts.exe present >> "%LOG%") else (echo [OK] SystemInterrupts.exe absent >> "%LOG%")
if exist "%TEMP%\tmpzypth_xw.py" (echo [DANGER] tmpzypth_xw.py present >> "%LOG%") else (echo [OK] tmpzypth_xw.py absent >> "%LOG%")
if exist "%TEMP%\elevation_debug.log" (echo [SUSPECT] elevation_debug.log present >> "%LOG%") else (echo [OK] elevation_debug.log absent >> "%LOG%")

echo. >> "%LOG%"
echo [PY SCRIPTS IN TEMP] >> "%LOG%"
dir /s /b "%TEMP%\*.py" 2>nul >> "%LOG%" || echo [OK] No .py in Temp >> "%LOG%"

echo. >> "%LOG%"
echo [REGISTRY] >> "%LOG%"
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" >> "%LOG%" 2>nul

echo. >> "%LOG%"
echo [SUSPICIOUS NETWORK] >> "%LOG%"
netstat -ano | find ":7029" >> "%LOG%" 2>nul || echo [OK] Port 7029 inactive >> "%LOG%"
netstat -ano | find "192.162.199" >> "%LOG%" 2>nul || echo [OK] C2 IP not connected >> "%LOG%"

echo. >> "%LOG%"
echo [ALL SCHEDULED TASKS] >> "%LOG%"
schtasks /query /fo LIST 2>nul | findstr /i "TaskName" >> "%LOG%"

echo. >> "%LOG%"
echo [STARTUP FOLDER] >> "%LOG%"
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup" dir "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup" >> "%LOG%" 2>nul

echo. >> "%LOG%"
echo ============================================================ >> "%LOG%"
echo END OF REPORT >> "%LOG%"

start notepad "%LOG%"
:skip_report

if "%VALIDATE_STEAM%"=="1" (
    echo === 8. Triggering Steam Verify Integrity (4262460) ===
    echo [Step 8] Triggering Steam validation >> "%DEBUG_LOG%"
    start "" "steam://validate/4262460"
)

echo === 9. System file integrity check (optional, slow) ===
echo [*] Running SFC and DISM restore health...
sfc /scannow >nul 2>&1
dism /online /cleanup-image /restorehealth >nul 2>&1

echo Completed successfully at %DATE% %TIME% >> "%DEBUG_LOG%"
echo.
echo [+] Done. A reboot is recommended to finish network and kernel cache resets.
echo.
pause
endlocal

@echo off
setlocal EnableDelayedExpansion

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"

set "REG_KEY=HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity"

echo Checking Memory Integrity status...
set "CFG_STATE=Not Configured / Default"
for /f "tokens=2,*" %%A in ('reg query "%REG_KEY%" /v Enabled 2^>nul ^| findstr /i "Enabled"') do (
    set "RAW_VAL=%%B"
)

if defined RAW_VAL (
    for /f "tokens=* delims= " %%V in ("!RAW_VAL!") do set "RAW_VAL=%%V"
    if /i "!RAW_VAL!"=="0x1" set "CFG_STATE=On (Enabled = 1)"
    if /i "!RAW_VAL!"=="0x0" set "CFG_STATE=Off (Disabled = 0)"
    if "!CFG_STATE!"=="Not Configured / Default" set "CFG_STATE=Custom (!RAW_VAL!)"
)

set "RUN_STATE=Unknown"
for /f "delims=" %%S in ('powershell -NoProfile -Command "$dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue; if ($null -eq $dg) { 'Unavailable' } elseif ($dg.SecurityServicesRunning -contains 2) { 'On (Running)' } else { 'Off (Not Running)' }"') do (
    set "RUN_STATE=%%S"
)

echo.
echo Configured Registry State : %CFG_STATE%
echo Actual Running State      : %RUN_STATE%
echo.

if /i "%RUN_STATE%"=="On (Running)" (
    echo Memory Integrity is currently active. Disabling in registry...
    reg add "%REG_KEY%" /v Enabled /t REG_DWORD /d 0 /f >nul 2>&1
    if !errorlevel! equ 0 (
        echo [OK] Memory Integrity has been set to Disabled ^(0^).
        echo [!]  A restart is REQUIRED before mapping the driver.
        echo.
        set /p "REBOOT=Restart your PC now? (Y/N): "
        if /i "!REBOOT!"=="Y" shutdown /r /t 5
    ) else (
        echo [ERROR] Failed to update registry. Check Group Policy or MDM restrictions.
    )
    pause
    exit /b
)

if /i not "%CFG_STATE%"=="Off (Disabled = 0)" (
    reg add "%REG_KEY%" /v Enabled /t REG_DWORD /d 0 /f >nul 2>&1
)

echo.
pause
endlocal
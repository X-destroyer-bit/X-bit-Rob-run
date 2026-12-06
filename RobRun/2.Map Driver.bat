@echo off
setlocal EnableDelayedExpansion

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"

for %%F in (kazei-mapper.exe kazei-driver.sys kazei-injector.exe Kazei.dll) do (
    if not exist "%%F" (
        echo [ERROR] Missing required file: %%F
        echo Make sure this .bat file is in the same folder as your mapper, driver, injector, and DLL.
        pause
        exit /b
    )
)

if not exist "logs" mkdir "logs"
echo [run %date% %time%] Starting MapAndInject>> "logs\run.log"

echo [1/2] Mapping driver...
powershell -NoProfile -Command "$ErrorActionPreference='Continue'; cmd /c 'kazei-mapper.exe kazei-driver.sys --nowait 2>&1' | Tee-Object -FilePath 'logs\run.log' -Append; exit $LASTEXITCODE"
if %errorlevel% neq 0 (
    echo [WARNING] Mapper exited with code %errorlevel%.
)
echo.
pause
endlocal
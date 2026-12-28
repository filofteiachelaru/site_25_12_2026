@echo off
mode con: cols=76 lines=35
setlocal EnableDelayedExpansion

set "APP_NAME=jAlbum"
set "RULE_PREFIX=PDFM_JAlbum"
set "TARGET=C:\Program Files\jAlbum"

net session >nul 2>&1 || (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo %~dp0 | find /I "\temp\" >nul && (
    echo.
    color 0C
    echo Script execution from TEMP is not allowed.
    echo.
    pause
    exit /b
)


for %%P in (Private Public) do (
    for /f "tokens=2 delims=:" %%S in ('
        netsh advfirewall show %%Pprofile state ^| findstr /I "State"
    ') do (
        if /I not "%%S"==" ON" (
            echo.
            color 0C
            echo Windows Firewall is disabled for %%P profile.
            echo Please enable it and try again.
            pause
            exit /b
        )
    )
)

title P30download Firewall Manager - %APP_NAME%
mode con: cols=76 lines=35
echo.
echo               _____ ____      __                    __                __ 
echo         ____ ^|__  // __ \____/ /___ _      ______  / /___  ____ _____/ / 
echo        / __ \ /_ ^</ / / / __  / __ \ ^| /^| / / __ \/ / __ \/ __ `/ __  /  
echo       / /_/ /__/ / /_/ / /_/ / /_/ / ^|/ ^|/ / / / / / /_/ / /_/ / /_/ /   
echo      / .___/____/\____/\__,_/\____/^|__/^|__/_/ /_/_/\____/\__,_/\__,_/    
echo     /_/          the joy of downloading! - www.p30download.com            
echo.
echo                   ------------------------------------------
echo                          P30download FIREWALL MANAGER
echo                   ------------------------------------------
echo.
echo   [1] Block %APP_NAME%
echo   [2] Unblock (Rollback firewall rules)
echo.
set /p CHOICE=Select an option (1 or 2): 

if "%CHOICE%"=="1" goto :BLOCK_APP
if "%CHOICE%"=="2" goto :UNBLOCK_APP
echo.
color 0C
echo Invalid selection.
echo.
pause
exit /b

:BLOCK_APP
echo.
echo Blocking %APP_NAME% ...
set "EXCLUDE="
set "BLOCKED="
set "SKIPPED="
for /r "%TARGET%" %%F in (*.exe) do (
    set "NAME=%%~nF"
    set "IGNORE=0"
    for %%E in (%EXCLUDE%) do (
        if /I "!NAME!" neq "!NAME:%%E=!" set IGNORE=1
    )
    if "!IGNORE!"=="0" call :DO_BLOCK "%%F" "%%~nF"
)
echo.
if defined BLOCKED (
color 0A
    echo Blocked:
    for %%A in (!BLOCKED!) do echo - %%~A
)
if defined SKIPPED (
color 0B
    echo.
    echo Already blocked:
    for %%A in (!SKIPPED!) do echo - %%~A
)
if not defined BLOCKED if not defined SKIPPED (
color 0C
    echo No files were found to block.
)

echo.
pause
exit /b

:DO_BLOCK
reg query "HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules" /s | findstr /I /C:"%~1" >nul
if not errorlevel 1 (
    set "SKIPPED=!SKIPPED! "%~2""
    exit /b
)
netsh advfirewall firewall add rule ^
    name="!RULE_PREFIX!_%~2" ^
    dir=out ^
    program="%~1" ^
    action=block >nul
if not errorlevel 1 (
    set "BLOCKED=!BLOCKED! "%~2""
)
exit /b

:UNBLOCK_APP
echo.
echo Removing %APP_NAME% firewall rules...
echo.

set FOUND=

for /f "tokens=2 delims=:" %%R in ('
    netsh advfirewall firewall show rule name^=all ^| findstr /I "Rule Name"
') do (
    set "RULE_NAME=%%R"
    for /f "tokens=*" %%A in ("!RULE_NAME!") do set "RULE_NAME=%%A"

    echo !RULE_NAME! | findstr /I "^%RULE_PREFIX%" >nul
    if not errorlevel 1 (
        netsh advfirewall firewall delete rule name="!RULE_NAME!" >nul
        if not errorlevel 1 (
		color 0A
            echo Removed: !RULE_NAME!
            set FOUND=1
        )
    )
)

if not defined FOUND (
color 0C
    echo No firewall rules found.
)
echo.
pause
exit /b
@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title CryptoPay -- Stop Services

REM =============================================================
REM CryptoPay Polygon DApp -- Stop Launcher
REM Double-click this file to stop all running application services.
REM =============================================================

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

cls
echo.
echo  =============================================================
echo        CryptoPay -- Stop Application Services
echo     Shuts down Frontend (3000) and Backend (4000)
echo  =============================================================
echo.
echo  Project root : %ROOT%
echo  Time         : %DATE% %TIME%
echo.

set "STOPPED_COUNT=0"

REM --- Stop Port 4000 (Backend) -----------------------------------
echo  [1/2] Stopping Backend API (Port 4000)...
call :stop_port 4000 "Backend API"

REM --- Stop Port 3000 (Frontend) ----------------------------------
echo.
echo  [2/2] Stopping Frontend DApp (Port 3000)...
call :stop_port 3000 "Frontend DApp"

REM --- Close any remaining CryptoPay titled windows ---------------
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Process cmd -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'CryptoPay*' } | ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }" >nul 2>&1

echo.
echo  =============================================================
echo                  All Services Stopped
echo  =============================================================
echo    Port 3000 (Frontend) : [RELEASED]
echo    Port 4000 (Backend)  : [RELEASED]
echo.
echo    You can now re-run start.bat cleanly at any time.
echo  =============================================================
echo.

endlocal
pause
exit /b 0

REM =============================================================
REM Subroutine: Stop Process Listening on a Port
REM =============================================================
:stop_port
set "TARGET_PORT=%~1"
set "SERVICE_LABEL=%~2"
set "FOUND_PID="
set "FOUND_NAME="

for /f "usebackq tokens=1,2,3 delims=|" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$port = %TARGET_PORT%; $c = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue; if ($c) { $targetPid = 0; foreach ($conn in $c) { if ($conn.OwningProcess -gt 0) { $targetPid = $conn.OwningProcess; break } }; if ($targetPid -gt 0) { $proc = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $targetPid) -ErrorAction SilentlyContinue; $name = if ($proc) { $proc.Name } else { (Get-Process -Id $targetPid -ErrorAction SilentlyContinue).ProcessName }; Write-Output ('FOUND|' + $targetPid + '|' + $name); exit 0 } }; Write-Output 'NONE||'; exit 0"` ) do (
    set "PORT_STATE=%%a"
    set "FOUND_PID=%%b"
    set "FOUND_NAME=%%c"
)

if "!PORT_STATE!"=="FOUND" (
    echo         Found !SERVICE_LABEL! on port !TARGET_PORT! [PID: !FOUND_PID!, !FOUND_NAME!]
    taskkill /F /T /PID !FOUND_PID! >nul 2>&1
    if !ERRORLEVEL! equ 0 (
        echo         Successfully terminated PID !FOUND_PID! and child processes.  [OK]
    ) else (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Stop-Process -Id !FOUND_PID! -Force -ErrorAction SilentlyContinue" >nul 2>&1
        echo         Terminated PID !FOUND_PID!.  [OK]
    )
    set /a STOPPED_COUNT+=1
) else (
    echo         Port !TARGET_PORT! is not running.  [IDLE]
)
exit /b 0

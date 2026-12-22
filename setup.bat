@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title CryptoPay -- First-Time Setup

REM =============================================================
REM CryptoPay -- First-Time Setup
REM Run this ONCE before using start.bat for the first time.
REM =============================================================

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

cls
echo.
echo  =============================================================
echo             CryptoPay -- First-Time Setup
echo     Run this ONCE before using start.bat for the first time.
echo  =============================================================
echo.
echo  Project root : %ROOT%
echo.

REM --- 1. Check Node.js ------------------------------------------
echo [1/4] Checking Node.js...
where node >nul 2>&1
if %ERRORLEVEL% neq 0 (
    echo  [ERROR] Node.js is not installed. Download from https://nodejs.org/
    pause
    exit /b 1
)
for /f "tokens=*" %%v in ('node --version 2^>nul') do echo         Node.js %%v  [OK]

REM --- 2. Install Frontend Dependencies --------------------------
echo.
echo [2/4] Installing frontend dependencies (project root)...
echo       (This may take several minutes on first run.)
cd /d "%ROOT%"
call npm install
if %ERRORLEVEL% neq 0 (
    echo  [ERROR] Frontend npm install failed. Check the output above.
    pause
    exit /b 1
)
echo         Frontend dependencies installed  [OK]

REM --- 3. Install Backend Dependencies ---------------------------
echo.
echo [3/4] Installing backend dependencies (backend/)...
cd /d "%ROOT%\backend"
call npm install
if %ERRORLEVEL% neq 0 (
    echo  [ERROR] Backend npm install failed. Check the output above.
    pause
    exit /b 1
)
echo         Backend dependencies installed  [OK]

REM --- 4. Check Python ML Environment ----------------------------
echo.
echo [4/4] Checking Python ML environment...
set "PY_VENV=%ROOT%\polygon-ml-dataset\.venv\Scripts\python.exe"
if exist "%PY_VENV%" (
    "%PY_VENV%" -c "import joblib, numpy, sklearn" >nul 2>&1
    if !ERRORLEVEL! equ 0 (
        echo         polygon-ml-dataset\.venv is ready  [OK]
        goto :ml_done
    ) else (
        echo  [INFO] venv exists but ML packages need installing...
        "%PY_VENV%" -m pip install -r "%ROOT%\polygon-ml-dataset\requirements.txt" joblib scikit-learn numpy pandas
    )
) else (
    echo  [INFO] Creating Python venv in polygon-ml-dataset\.venv ...
    where python >nul 2>&1
    if !ERRORLEVEL! equ 0 (
        python -m venv "%ROOT%\polygon-ml-dataset\.venv"
        "%PY_VENV%" -m pip install --upgrade pip >nul 2>&1
        "%PY_VENV%" -m pip install -r "%ROOT%\polygon-ml-dataset\requirements.txt" joblib scikit-learn numpy pandas
    ) else (
        echo  [WARNING] Python not found. Skipping ML environment setup.
        echo            Install Python from https://python.org/ and re-run setup.bat.
        goto :ml_done
    )
)
:ml_done

echo.
echo  =============================================================
echo                      Setup Complete!
echo  =============================================================
echo    Next steps:
echo    1. Make sure your .env.local file is configured.
echo       Copy .env.local.example to .env.local if needed.
echo    2. Make sure backend\.env is configured.
echo       Copy backend\.env.example to backend\.env if needed.
echo    3. Double-click start.bat to launch the application.
echo  =============================================================
echo.

endlocal
pause

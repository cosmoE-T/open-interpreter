@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Cosmo VPN Setup

echo.
echo   Cosmo VPN
echo   =========
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
if errorlevel 1 (
    echo.
    echo Setup failed. Try running install.bat as Administrator.
    pause
    exit /b 1
)
echo.
pause
endlocal

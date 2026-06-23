@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Cosmo VPN — Build Installer

echo.
echo   Cosmo VPN — Build Windows Installer
echo   ===================================
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Installer
set ERR=%ERRORLEVEL%

echo.
if %ERR% NEQ 0 (
    echo Build failed. See messages above.
) else (
    echo Open the dist folder to find CosmoVPN-Setup-1.1.0.exe
    explorer "%~dp0dist" 2>nul
)
pause
exit /b %ERR%

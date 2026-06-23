# Install Cosmo VPN client on Windows.
param(
    [string]$ConfigPath = '',
    [switch]$Startup
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')

$root = Get-CosmoRoot
Write-CosmoBanner
Write-Host "==> Installing Cosmo VPN v$CosmoVpnVersion"

$iconScript = Join-Path $root 'scripts\generate-branding.py'
if (Test-Path $iconScript) {
    python $iconScript 2>$null
    if ($LASTEXITCODE -ne 0) { python3 $iconScript 2>$null }
}

Install-WireGuard

$launcher = Join-Path $root 'app\CosmoVPN.bat'
New-DesktopShortcut -TargetPath $launcher
New-StartMenuShortcut -TargetPath $launcher

if ($Startup) {
    Register-CosmoStartup
}

if ($ConfigPath) {
    Import-WireGuardConfig -SourcePath $ConfigPath
}

Write-Host ''
Write-Host 'Cosmo VPN is ready.' -ForegroundColor Green
Write-Host "  Config : $DefaultConfigDir"
Write-Host '  App    : Desktop + Start Menu'
Write-Host '  Tray   : Minimize to system tray for quick connect'
Write-Host ''
Write-Host 'Tip: build a proper installer with .\install.ps1 -Installer'

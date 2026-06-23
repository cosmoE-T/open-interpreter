# Remove Cosmo VPN Windows shortcuts and optional startup entry.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'scripts\Common.ps1')

Write-CosmoBanner
Unregister-CosmoStartup

$desktop = [Environment]::GetFolderPath('Desktop')
$desktopLink = Join-Path $desktop 'Cosmo VPN.lnk'
if (Test-Path $desktopLink) { Remove-Item $desktopLink -Force }

$startMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Cosmo VPN'
if (Test-Path $startMenu) { Remove-Item $startMenu -Recurse -Force }

Write-Host "Config kept at $DefaultConfigDir"
Write-Host 'WireGuard stays installed — remove from Windows Settings if needed.'
Write-Host 'Uninstall complete.'

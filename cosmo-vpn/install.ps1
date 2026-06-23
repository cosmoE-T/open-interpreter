# Cosmo VPN — Windows installer
param(
    [switch]$Client,
    [switch]$Portable,
    [switch]$Installer,
    [switch]$Startup,
    [switch]$Help,
    [string]$ConfigPath = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $root 'scripts\Common.ps1')

function Show-Usage {
    @"

Cosmo VPN v$CosmoVpnVersion

Usage:
  .\install.ps1 [option]

Options:
  -Client                 Install WireGuard + Cosmo VPN app
  -ConfigPath <file>      Import a .conf during install
  -Startup                Start Cosmo VPN at Windows login (minimized)
  -Portable               Build portable zip in dist\
  -Installer             Build Windows setup .exe (Inno Setup)
  -Help                   Show help

Examples:
  Double-click install.bat
  .\install.ps1 -Client -Startup
  .\install.ps1 -Installer

"@
}

function Show-Menu {
    Write-CosmoBanner
    Write-Host @'
  1) Install Cosmo VPN (client)
  2) Install + start at login
  3) Build Windows installer (.exe)
  4) Build portable zip
  5) Help
  0) Exit

'@
    $choice = Read-Host 'Choice'
    switch ($choice) {
        '1' { & (Join-Path $root 'scripts\Install-Client.ps1') -ConfigPath $ConfigPath }
        '2' { & (Join-Path $root 'scripts\Install-Client.ps1') -ConfigPath $ConfigPath -Startup }
        '3' { & (Join-Path $root 'scripts\Build-Installer.ps1') }
        '4' { & (Join-Path $root 'scripts\Build-Portable.ps1') }
        '5' { Show-Usage }
        '0' { return }
        default { throw 'Invalid choice.' }
    }
}

if ($Help) { Show-Usage; return }
if ($Client) {
    & (Join-Path $root 'scripts\Install-Client.ps1') -ConfigPath $ConfigPath -Startup:$Startup
    return
}
if ($Portable) { & (Join-Path $root 'scripts\Build-Portable.ps1'); return }
if ($Installer) { & (Join-Path $root 'scripts\Build-Installer.ps1'); return }
if ($PSBoundParameters.Count -eq 0) { Show-Menu; return }
Show-Usage

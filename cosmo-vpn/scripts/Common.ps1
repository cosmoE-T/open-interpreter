# Cosmo VPN — shared Windows helpers
$ErrorActionPreference = 'Stop'

$script:CosmoVpnVersion = '1.1.0'
$script:AppName = 'Cosmo VPN'
$script:DefaultConfigDir = Join-Path $env:APPDATA 'CosmoVPN'
$script:DefaultConfFile = Join-Path $script:DefaultConfigDir 'cosmo-vpn.conf'
$script:SettingsFile = Join-Path $script:DefaultConfigDir 'settings.json'

function Get-CosmoRoot {
    if ($env:COSMO_VPN_ROOT) { return $env:COSMO_VPN_ROOT }
    return (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Ensure-ConfigDir {
    param([string]$Path = $script:DefaultConfigDir)
    if (-not (Test-Path $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}

function Get-Settings {
    Ensure-ConfigDir
    if (Test-Path $script:SettingsFile) {
        return Get-Content $script:SettingsFile -Raw | ConvertFrom-Json
    }
    return [pscustomobject]@{
        ServerHost = ''
        AdminPort  = 51821
    }
}

function Save-Settings {
    param(
        [string]$ServerHost,
        [int]$AdminPort = 51821
    )
    Ensure-ConfigDir
    [pscustomobject]@{
        ServerHost = $ServerHost
        AdminPort  = $AdminPort
    } | ConvertTo-Json | Set-Content -Path $script:SettingsFile -Encoding UTF8
}

function Get-WireGuardExe {
    $paths = @(
        "${env:ProgramFiles}\WireGuard\wireguard.exe",
        "${env:ProgramFiles(x86)}\WireGuard\wireguard.exe"
    )
    foreach ($path in $paths) {
        if (Test-Path $path) { return $path }
    }
    return $null
}

function Install-WireGuard {
    if (Get-WireGuardExe) {
        Write-Host 'WireGuard is already installed.'
        return
    }

    Write-Host 'Installing WireGuard...'
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id WireGuard.WireGuard -e --accept-package-agreements --accept-source-agreements
        return
    }

    $installer = Join-Path $env:TEMP 'wireguard-installer.exe'
    Write-Host 'Downloading WireGuard installer...'
    Invoke-WebRequest -Uri 'https://download.wireguard.com/windows-client/wireguard-installer.exe' -OutFile $installer
    Start-Process -FilePath $installer -Wait
    Remove-Item $installer -ErrorAction SilentlyContinue
}

function Import-WireGuardConfig {
    param([string]$SourcePath)

    if (-not (Test-Path $SourcePath)) {
        throw "Config file not found: $SourcePath"
    }

    Ensure-ConfigDir
    Copy-Item -Path $SourcePath -Destination $script:DefaultConfFile -Force
    Write-Host "Saved tunnel config: $script:DefaultConfFile"
    Write-Host 'Press CONNECT in Cosmo VPN to activate the tunnel.'
}

function New-DesktopShortcut {
    param(
        [string]$Name = 'Cosmo VPN',
        [string]$TargetPath
    )

    $desktop = [Environment]::GetFolderPath('Desktop')
    $shortcutPath = Join-Path $desktop "$Name.lnk"
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $TargetPath
    $shortcut.WorkingDirectory = Split-Path $TargetPath -Parent
    $icon = Join-Path (Get-CosmoRoot) 'assets\icon.ico'
    if (Test-Path $icon) { $shortcut.IconLocation = $icon }
    $shortcut.Description = 'Cosmo VPN — personal WireGuard client'
    $shortcut.Save()
    Write-Host "Desktop shortcut: $shortcutPath"
}

function New-StartMenuShortcut {
    param([string]$TargetPath)

    $programs = [Environment]::GetFolderPath('Programs')
    $folder = Join-Path $programs 'Cosmo VPN'
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    $shortcutPath = Join-Path $folder 'Cosmo VPN.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $TargetPath
    $shortcut.WorkingDirectory = Split-Path $TargetPath -Parent
    $icon = Join-Path (Get-CosmoRoot) 'assets\icon.ico'
    if (Test-Path $icon) { $shortcut.IconLocation = $icon }
    $shortcut.Description = 'Cosmo VPN'
    $shortcut.Save()
}

function Open-AdminPanel {
    param(
        [string]$ServerHost,
        [int]$Port = 51821
    )
    if (-not $ServerHost) { throw 'Server host is required.' }
    Start-Process "http://${ServerHost}:${Port}"
}

function Register-CosmoStartup {
    $launcher = Join-Path (Get-CosmoRoot) 'app\CosmoVPN.bat'
    $cmd = "`"$launcher`" -Minimized"
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' `
        -Name 'CosmoVPN' -Value $cmd -Type String
    Write-Host 'Registered Cosmo VPN to start at login (minimized).'
}

function Unregister-CosmoStartup {
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' `
        -Name 'CosmoVPN' -ErrorAction SilentlyContinue
}

function Write-CosmoBanner {
    Write-Host ''
    Write-Host '  Cosmo VPN' -ForegroundColor Magenta
    Write-Host '  ---------' -ForegroundColor DarkGray
    Write-Host '  Personal WireGuard for Windows' -ForegroundColor Gray
    Write-Host ''
}

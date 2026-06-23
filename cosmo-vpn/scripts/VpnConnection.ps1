# Cosmo VPN — WireGuard tunnel control for Windows
$ErrorActionPreference = 'Stop'

function Get-WgExe {
    $paths = @(
        "${env:ProgramFiles}\WireGuard\wg.exe",
        "${env:ProgramFiles(x86)}\WireGuard\wg.exe"
    )
    foreach ($path in $paths) {
        if (Test-Path $path) { return $path }
    }
    return $null
}

function Get-CosmoTunnelName {
    param([string]$ConfigPath = $script:DefaultConfFile)
    if (-not $ConfigPath) { return 'cosmo-vpn' }
    return [System.IO.Path]::GetFileNameWithoutExtension($ConfigPath)
}

function Get-CosmoTunnelStatus {
    param([string]$ConfigPath = $script:DefaultConfFile)

    $wg = Get-WgExe
    if (-not $wg) {
        return [pscustomobject]@{
            Installed = $false
            Connected = $false
            Tunnel    = ''
            Detail    = 'WireGuard not installed'
        }
    }

    $name = Get-CosmoTunnelName -ConfigPath $ConfigPath
    $output = & $wg show $name 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $output) {
        return [pscustomobject]@{
            Installed = $true
            Connected = $false
            Tunnel    = $name
            Detail    = 'Disconnected'
        }
    }

    $detail = ($output | Out-String).Trim()
    return [pscustomobject]@{
        Installed = $true
        Connected = $true
        Tunnel    = $name
        Detail    = $detail
    }
}

function Connect-CosmoTunnel {
    param([string]$ConfigPath = $script:DefaultConfFile)

    if (-not (Test-Path $ConfigPath)) {
        throw "No tunnel config found. Import a .conf file first.`nExpected: $ConfigPath"
    }

    $wgUi = Get-WireGuardExe
    if (-not $wgUi) {
        throw 'WireGuard is not installed. Run install.bat first.'
    }

    $name = Get-CosmoTunnelName -ConfigPath $ConfigPath
    $status = Get-CosmoTunnelStatus -ConfigPath $ConfigPath
    if ($status.Connected) { return $status }

  # Re-install ensures service exists and tunnel comes up.
    & $wgUi /uninstalltunnelservice $name 2>$null | Out-Null
    $proc = Start-Process -FilePath $wgUi -ArgumentList @('/installtunnelservice', $ConfigPath) -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        throw "Failed to start tunnel (exit $($proc.ExitCode)). Try running Cosmo VPN as Administrator."
    }

    Start-Sleep -Milliseconds 800
    return Get-CosmoTunnelStatus -ConfigPath $ConfigPath
}

function Disconnect-CosmoTunnel {
    param([string]$ConfigPath = $script:DefaultConfFile)

    $wgUi = Get-WireGuardExe
    if (-not $wgUi) { return }

    $name = Get-CosmoTunnelName -ConfigPath $ConfigPath
    & $wgUi /uninstalltunnelservice $name 2>$null | Out-Null
    Start-Sleep -Milliseconds 400
    return Get-CosmoTunnelStatus -ConfigPath $ConfigPath
}

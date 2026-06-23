# Build portable Cosmo VPN zip for Windows.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')

$root = Get-CosmoRoot
$dist = Join-Path $root 'dist'
$zipName = "CosmoVPN-$CosmoVpnVersion-windows-x64.zip"
$zipPath = Join-Path $dist $zipName
$stage = Join-Path $dist 'CosmoVPN-portable'

Write-CosmoBanner
Write-Host '==> Building portable package...'

$iconScript = Join-Path $root 'scripts\generate-branding.py'
if (Test-Path $iconScript) { python $iconScript 2>$null }

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null

$items = @(
    'install.bat', 'install.ps1', 'uninstall.bat', 'uninstall.ps1',
    'README.md', 'LICENSE', 'config', 'scripts', 'app', 'assets', 'server'
)
foreach ($item in $items) {
    $source = Join-Path $root $item
    if (Test-Path $source) {
        Copy-Item -Path $source -Destination (Join-Path $stage $item) -Recurse -Force
    }
}

if (-not (Test-Path $dist)) { New-Item -ItemType Directory -Path $dist -Force | Out-Null }
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zipPath -Force
Write-Host "Done: $zipPath" -ForegroundColor Green

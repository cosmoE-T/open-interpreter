# Stage files and build Cosmo VPN Windows installer (Inno Setup).
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')

function Find-InnoSetup {
    $candidates = @(
        $env:INNO_SETUP_PATH,
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
        "${env:ProgramFiles}\Inno Setup 6\ISCC.exe",
        "${env:LocalAppData}\Programs\Inno Setup 6\ISCC.exe"
    ) | Where-Object { $_ -and (Test-Path $_) }

    if ($candidates) { return $candidates[0] }

    $searchRoots = @(
        "${env:ProgramFiles(x86)}",
        "${env:ProgramFiles}",
        $env:LocalAppData
    )
    foreach ($root in $searchRoots) {
        if (-not $root -or -not (Test-Path $root)) { continue }
        $hit = Get-ChildItem -Path $root -Filter 'ISCC.exe' -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match 'Inno Setup' } |
            Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Ensure-Branding {
    param([string]$Root)

    $icon = Join-Path $Root 'assets\icon.ico'
    if (Test-Path $icon) { return }

    $iconScript = Join-Path $Root 'scripts\generate-branding.py'
    if (-not (Test-Path $iconScript)) {
        throw "Missing branding script and icon: $iconScript"
    }

    Write-Host '==> Generating icons...'
    $python = @('python', 'python3', 'py') | Where-Object { Get-Command $_ -ErrorAction SilentlyContinue } | Select-Object -First 1
    if (-not $python) {
        throw 'Python is required once to generate assets\icon.ico. Install Python or run: python scripts\generate-branding.py'
    }

    & $python $iconScript
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $icon)) {
        throw "Failed to generate icon.ico at $icon"
    }
}

$root = Get-CosmoRoot
$staging = Join-Path $root 'dist\staging'
$iss = Join-Path $root 'installer\CosmoVPN.iss'

Write-CosmoBanner
Write-Host '==> Building Cosmo VPN installer...'

Ensure-Branding -Root $root

if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
New-Item -ItemType Directory -Path $staging -Force | Out-Null

$items = @(
    'install.bat', 'install.ps1', 'uninstall.bat', 'uninstall.ps1',
    'README.md', 'LICENSE', 'config', 'scripts', 'app', 'assets', 'server'
)
foreach ($item in $items) {
    $source = Join-Path $root $item
    if (Test-Path $source) {
        Copy-Item -Path $source -Destination (Join-Path $staging $item) -Recurse -Force
    }
}

$iscc = Find-InnoSetup
if (-not $iscc) {
    Write-Host ''
    Write-Host 'Inno Setup ISCC.exe not found.' -ForegroundColor Yellow
    Write-Host 'Staged files are ready at:' -ForegroundColor Yellow
    Write-Host "  $staging"
    Write-Host ''
    Write-Host 'Set INNO_SETUP_PATH to your ISCC.exe, for example:' -ForegroundColor Yellow
    Write-Host '  $env:INNO_SETUP_PATH = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"'
    Write-Host '  .\install.ps1 -Installer'
    exit 1
}

Write-Host "==> Using Inno Setup: $iscc"
& $iscc $iss
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

$setup = Get-ChildItem (Join-Path $root 'dist') -Filter 'CosmoVPN-Setup-*.exe' |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1

Write-Host ''
Write-Host "Done! Your installer is here:" -ForegroundColor Green
Write-Host "  $($setup.FullName)"
Write-Host ''
Write-Host 'Double-click that .exe on any Windows PC to install Cosmo VPN.'

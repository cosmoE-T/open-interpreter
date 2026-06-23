# Cosmo VPN — desktop app with tray, animations, and one-click connect
param([switch]$Minimized)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts\Common.ps1')
. (Join-Path $root 'scripts/VpnConnection.ps1')

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:Exiting = $false
$script:Settings = Get-Settings
$script:IconRoot = Join-Path $root 'assets'

$xamlPath = Join-Path $PSScriptRoot 'CosmoVPN.xaml'
[xml]$xaml = Get-Content $xamlPath -Raw
$xaml = $xaml.OuterXml -replace 'Text=""', ''
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$hostBox = $window.FindName('HostBox')
$portBox = $window.FindName('PortBox')
$statusText = $window.FindName('StatusText')
$statusSub = $window.FindName('StatusSub')
$statusDot = $window.FindName('StatusDot')
$connectBtn = $window.FindName('ConnectBtn')
$orbitSpin = $window.FindName('OrbitSpin')
$dotSpin = $window.FindName('DotSpin')
$pulseRing = $window.FindName('PulseRing')

$hostBox.Text = $script:Settings.ServerHost
$portBox.Text = [string]$script:Settings.AdminPort

function Save-CurrentSettings {
    $port = 51821
    [void][int]::TryParse($portBox.Text, [ref]$port)
    Save-Settings -ServerHost $hostBox.Text.Trim() -AdminPort $port
}

function Set-UiStatus {
    param(
        [string]$Title,
        [string]$Subtitle,
        [string]$Color,
        [bool]$Connected,
        [bool]$Connecting = $false
    )
    $statusText.Text = $Title
    $statusSub.Text = $Subtitle
    $statusDot.Fill = [Windows.Media.SolidColorBrush]::new(
        [Windows.Media.ColorConverter]::ConvertFromString($Color))

    if ($Connecting) {
        $connectBtn.Content = 'CONNECTING...'
        $connectBtn.IsEnabled = $false
    }
    elseif ($Connected) {
        $connectBtn.Content = 'DISCONNECT'
        $connectBtn.IsEnabled = $true
        Start-OrbitAnimation
        Start-PulseAnimation
    }
    else {
        $connectBtn.Content = 'CONNECT'
        $connectBtn.IsEnabled = (Test-Path $script:DefaultConfFile)
        Stop-Animations
    }

    if ($script:Notify) {
        $script:Notify.Text = if ($Connected) { 'Cosmo VPN — Connected' } else { 'Cosmo VPN — Disconnected' }
    }
}

function Start-OrbitAnimation {
    if ($script:OrbitStory) { return }
    $da = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 360,
        [System.Windows.Duration]::new([TimeSpan]::FromSeconds(8)))
    $da.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $script:OrbitStory = New-Object System.Windows.Media.Animation.Storyboard
    [void]$script:OrbitStory.Children.Add($da)
    [System.Windows.Media.Animation.Storyboard]::SetTarget($da, $orbitSpin)
    [System.Windows.Media.Animation.Storyboard]::SetTargetProperty($da,
        [System.Windows.PropertyPath]::new('(RotateTransform.Angle)'))
    $script:OrbitStory.Begin()

    $da2 = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 360,
        [System.Windows.Duration]::new([TimeSpan]::FromSeconds(5)))
    $da2.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $script:DotStory = New-Object System.Windows.Media.Animation.Storyboard
    [void]$script:DotStory.Children.Add($da2)
    [System.Windows.Media.Animation.Storyboard]::SetTarget($da2, $dotSpin)
    [System.Windows.Media.Animation.Storyboard]::SetTargetProperty($da2,
        [System.Windows.PropertyPath]::new('(RotateTransform.Angle)'))
    $script:DotStory.Begin()
}

function Start-PulseAnimation {
    if ($script:PulseStory) { return }
    $da = New-Object System.Windows.Media.Animation.DoubleAnimation(0.12, 0.45,
        [System.Windows.Duration]::new([TimeSpan]::FromSeconds(1.6)))
    $da.AutoReverse = $true
    $da.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $script:PulseStory = New-Object System.Windows.Media.Animation.Storyboard
    [void]$script:PulseStory.Children.Add($da)
    [System.Windows.Media.Animation.Storyboard]::SetTarget($da, $pulseRing)
    [System.Windows.Media.Animation.Storyboard]::SetTargetProperty($da,
        [System.Windows.PropertyPath]::new('Opacity'))
    $script:PulseStory.Begin()
}

function Stop-Animations {
    foreach ($storyName in @('OrbitStory', 'DotStory', 'PulseStory')) {
        $story = Get-Variable -Name $storyName -Scope Script -ValueOnly -ErrorAction SilentlyContinue
        if ($story) {
            $story.Stop()
            Set-Variable -Name $storyName -Value $null -Scope Script
        }
    }
    $pulseRing.Opacity = 0.15
}

function Refresh-ConnectionUi {
    $status = Get-CosmoTunnelStatus
    if (-not $status.Installed) {
        Set-UiStatus 'Setup needed' 'Run install.bat to install WireGuard' '#FFB84D' $false
        return
    }
    if (-not (Test-Path $script:DefaultConfFile)) {
        Set-UiStatus 'No config' 'Import a WireGuard .conf file' '#FFB84D' $false
        return
    }
    if ($status.Connected) {
        Set-UiStatus 'Connected' "Tunnel: $($status.Tunnel)" '#3DDC97' $true
    }
    else {
        Set-UiStatus 'Disconnected' 'Press CONNECT to go through the stars' '#8B93B3' $false
    }
}

function Set-WindowIcon {
    $iconPath = Join-Path $script:IconRoot 'icon.ico'
    if (-not (Test-Path $iconPath)) { return }
    $stream = [System.IO.File]::OpenRead($iconPath)
    try {
        $window.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create($stream)
    } finally { $stream.Close() }
}

function Get-TrayIcon {
    param([bool]$Connected)
    $name = if ($Connected) { 'tray-connected.ico' } else { 'tray-disconnected.ico' }
    $path = Join-Path $script:IconRoot $name
    if (-not (Test-Path $path)) { $path = Join-Path $script:IconRoot 'icon.ico' }
    if (Test-Path $path) { return New-Object System.Drawing.Icon $path }
    return [System.Drawing.SystemIcons]::Shield
}

function Initialize-Tray {
    $status = Get-CosmoTunnelStatus
    $script:Notify = New-Object System.Windows.Forms.NotifyIcon
    $script:Notify.Icon = Get-TrayIcon -Connected $status.Connected
    $script:Notify.Text = 'Cosmo VPN'
    $script:Notify.Visible = $true

    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $show = $menu.Items.Add('Show Cosmo VPN')
    $connect = $menu.Items.Add('Connect')
    $disconnect = $menu.Items.Add('Disconnect')
    $admin = $menu.Items.Add('Open admin panel')
    $menu.Items.Add('-') | Out-Null
    $exit = $menu.Items.Add('Exit')

    $show.Add_Click({ Show-MainWindow })
    $connect.Add_Click({ Invoke-Connect })
    $disconnect.Add_Click({ Invoke-Disconnect })
    $admin.Add_Click({
        Save-CurrentSettings
        try { Open-AdminPanel -ServerHost $hostBox.Text.Trim() -Port ([int]$portBox.Text) }
        catch { [System.Windows.MessageBox]::Show($_.Exception.Message, 'Cosmo VPN') }
    })
    $exit.Add_Click({
        $script:Exiting = $true
        $script:Notify.Visible = $false
        $script:Notify.Dispose()
        $window.Close()
    })

    $script:Notify.ContextMenuStrip = $menu
    $script:Notify.Add_DoubleClick({ Show-MainWindow })
}

function Show-MainWindow {
    $window.Show()
    $window.WindowState = 'Normal'
    $window.Activate()
}

function Invoke-Connect {
    Save-CurrentSettings
    Set-UiStatus 'Connecting' 'Establishing secure tunnel...' '#7C5CFF' $false -Connecting $true
    try {
        $result = Connect-CosmoTunnel
        if ($result.Connected) {
            $script:Notify.Icon = Get-TrayIcon -Connected $true
            Set-UiStatus 'Connected' 'You are riding the cosmos' '#3DDC97' $true
            $script:Notify.ShowBalloonTip(3000, 'Cosmo VPN', 'Tunnel connected.', [System.Windows.Forms.ToolTipIcon]::Info)
        }
        else {
            throw 'Tunnel did not come up. Try running as Administrator.'
        }
    }
    catch {
        Refresh-ConnectionUi
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Cosmo VPN', 'OK', 'Error')
    }
}

function Invoke-Disconnect {
    try {
        Disconnect-CosmoTunnel | Out-Null
        $script:Notify.Icon = Get-TrayIcon -Connected $false
        Refresh-ConnectionUi
        $script:Notify.ShowBalloonTip(2500, 'Cosmo VPN', 'Tunnel disconnected.', [System.Windows.Forms.ToolTipIcon]::Info)
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Cosmo VPN', 'OK', 'Error')
    }
}

$connectBtn.Add_Click({
    $status = Get-CosmoTunnelStatus
    if ($status.Connected) { Invoke-Disconnect } else { Invoke-Connect }
})

$window.FindName('AdminBtn').Add_Click({
    Save-CurrentSettings
    try {
        Open-AdminPanel -ServerHost $hostBox.Text.Trim() -Port ([int]$portBox.Text)
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Cosmo VPN', 'OK', 'Error')
    }
})

$window.FindName('ImportBtn').Add_Click({
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter = 'WireGuard config (*.conf)|*.conf|All files (*.*)|*.*'
    if ($dialog.ShowDialog()) {
        try {
            Import-WireGuardConfig -SourcePath $dialog.FileName
            Refresh-ConnectionUi
            [System.Windows.MessageBox]::Show('Config imported. Press CONNECT.', 'Cosmo VPN', 'OK', 'Information')
        }
        catch {
            [System.Windows.MessageBox]::Show($_.Exception.Message, 'Cosmo VPN', 'OK', 'Error')
        }
    }
})

$window.FindName('WireGuardBtn').Add_Click({
    $wg = Get-WireGuardExe
    if ($wg) { Start-Process $wg }
    else { [System.Windows.MessageBox]::Show('Install WireGuard first (run install.bat).', 'Cosmo VPN', 'OK', 'Warning') }
})

$window.Add_Closing({
    param($sender, $e)
    if (-not $script:Exiting) {
        $e.Cancel = $true
        $window.Hide()
        $script:Notify.ShowBalloonTip(2000, 'Cosmo VPN', 'Still running in the tray.', [System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(4)
$timer.Add_Tick({ Refresh-ConnectionUi })
$timer.Start()

Set-WindowIcon
Initialize-Tray
Refresh-ConnectionUi

if ($Minimized) { $window.Hide() }
else { $window.Show() }

[System.Windows.Threading.Dispatcher]::Run()

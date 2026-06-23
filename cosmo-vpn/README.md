# Cosmo VPN

A standout personal WireGuard VPN for **Windows** — dark cosmic UI, orbital connect animation, system tray control, and a proper installer.

![Cosmo VPN](assets/icon.png)

## Standout features

- **Orbital connect animation** — spinning ring and pulsing glow when connected
- **One-click CONNECT / DISCONNECT** — no digging through WireGuard menus
- **System tray** — minimize to tray; connect, disconnect, and open admin from right-click
- **Tray icon states** — purple when disconnected, green when connected
- **Windows installer** — professional `.exe` setup via Inno Setup
- **Start at login** — optional minimized startup

## Quick start

### Option A — Installer (recommended)

On your **Windows PC** (with Inno Setup installed):

1. Open the `cosmo-vpn` folder
2. **Double-click `build-installer.bat`**

Or in PowerShell:

```powershell
cd cosmo-vpn
.\install.ps1 -Installer
```

Your installer appears at:

```
cosmo-vpn\dist\CosmoVPN-Setup-1.1.0.exe
```

If Inno isn't found automatically, set the path once:

```powershell
$env:INNO_SETUP_PATH = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
.\install.ps1 -Installer
```

Run `CosmoVPN-Setup-1.1.0.exe` on any Windows PC to install.

### Option B — Quick install

Double-click **`install.bat`**, then open **Cosmo VPN** from the desktop.

## Using the app

1. **Import config** — download `.conf` from your server admin panel
2. **CONNECT** — big gradient button; watch the orbit spin up
3. **Minimize** — app stays in the tray; double-click tray icon to show
4. **Tray menu** — Connect, Disconnect, Admin panel, Exit

Run as **Administrator** if connect fails (WireGuard tunnel services need elevation).

## Server (Linux VPS)

```bash
scp -r cosmo-vpn/ root@YOUR_VPS_IP:/opt/cosmo-vpn
ssh root@YOUR_VPS_IP
cd /opt/cosmo-vpn && cp config/env.example .env && nano .env
sudo bash server/install-linux.sh
```

## Commands

| Command | What it does |
|---------|----------------|
| `install.bat` | Install client + shortcuts |
| `.\install.ps1 -Client -Startup` | Install + start at login |
| `.\install.ps1 -Installer` | Build `CosmoVPN-Setup-*.exe` |
| `.\install.ps1 -Portable` | Build portable zip |
| `app\CosmoVPN.bat -Minimized` | Launch hidden to tray |

## Package layout

```
cosmo-vpn/
├── install.bat
├── app/
│   ├── CosmoVPN.ps1       # WPF app + tray + animations
│   └── CosmoVPN.xaml      # UI layout
├── installer/
│   └── CosmoVPN.iss       # Inno Setup script
├── scripts/
│   ├── VpnConnection.ps1  # Connect/disconnect logic
│   └── Build-Installer.ps1
└── assets/
    ├── icon.ico
    ├── tray-connected.ico
    └── tray-disconnected.ico
```

## Requirements

- Windows 10 or 11
- PowerShell 5.1+
- Administrator for tunnel connect (first time)

## License

MIT (Cosmo VPN). wg-easy server: AGPL-3.0.

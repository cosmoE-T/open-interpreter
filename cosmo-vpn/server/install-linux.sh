#!/usr/bin/env bash
# Install Cosmo VPN server (wg-easy) on a Linux VPS.
# Run on your VPS as root: sudo bash server/install-linux.sh
set -euo pipefail

COSMO_VPN_VERSION="1.1.0"
INSTALL_DIR="${INSTALL_DIR:-/opt/cosmo-vpn}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log() { printf '==> %s\n' "$*"; }
warn() { printf '!! %s\n' "$*" >&2; }
die() { warn "$*"; exit 1; }

[[ "${EUID}" -eq 0 ]] || die "Run as root: sudo bash $0"

log "Cosmo VPN server install v${COSMO_VPN_VERSION}"

if ! command -v docker >/dev/null 2>&1; then
  log "Installing Docker..."
  curl -fsSL https://get.docker.com | sh
fi

log "Enabling IP forwarding..."
cat >/etc/sysctl.d/99-cosmo-vpn.conf <<'EOF'
net.ipv4.ip_forward=1
net.ipv6.conf.all.forwarding=1
EOF
sysctl --system >/dev/null

if command -v ufw >/dev/null 2>&1; then
  log "Configuring firewall..."
  ufw allow OpenSSH || true
  ufw allow 51820/udp comment 'Cosmo VPN WireGuard' || true
  ufw allow 51821/tcp comment 'Cosmo VPN admin UI' || true
  ufw --force enable || true
fi

mkdir -p "${INSTALL_DIR}/config"
install -m 0644 "${ROOT}/config/docker-compose.yml" "${INSTALL_DIR}/config/"
install -m 0644 "${ROOT}/config/env.example" "${INSTALL_DIR}/config/"

if [[ ! -f "${INSTALL_DIR}/.env" ]]; then
  cp "${INSTALL_DIR}/config/env.example" "${INSTALL_DIR}/.env"
  PUBLIC_IP="$(curl -fsS --max-time 5 https://api.ipify.org 2>/dev/null || true)"
  if [[ -n "${PUBLIC_IP}" ]]; then
    sed -i "s/^INIT_HOST=.*/INIT_HOST=${PUBLIC_IP}/" "${INSTALL_DIR}/.env"
    log "Detected public IP: ${PUBLIC_IP}"
  fi
fi

if grep -qE '^INIT_PASSWORD=(change-me|$)' "${INSTALL_DIR}/.env"; then
  warn "Set INIT_PASSWORD in ${INSTALL_DIR}/.env before production use."
fi

log "Starting wg-easy..."
cd "${INSTALL_DIR}"
docker compose -f config/docker-compose.yml --env-file .env pull
docker compose -f config/docker-compose.yml --env-file .env up -d

HOST="$(grep '^INIT_HOST=' .env | cut -d= -f2-)"
PORT="$(grep '^UI_PORT=' .env | cut -d= -f2-)"
PORT="${PORT:-51821}"

cat <<EOF

Cosmo VPN server is running.

  Admin UI  : http://${HOST}:${PORT}
  WireGuard : UDP ${HOST}:51820

On Windows: open Cosmo VPN, enter ${HOST}, import your .conf, connect.

EOF

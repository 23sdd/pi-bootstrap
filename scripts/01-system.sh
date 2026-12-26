#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck source=scripts/lib.sh
source "${ROOT_DIR}/scripts/lib.sh"
load_env "${ENV_FILE:-${ROOT_DIR}/.env}"
require_root

log_info "[1/4] Updating base OS and installing terminal monitoring tools..."

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get upgrade -y -qq

apt-get install -y -qq \
  ca-certificates \
  curl \
  git \
  gnupg \
  htop \
  jq \
  lsb-release \
  ncdu \
  tmux \
  vim \
  wget

# btop provides rich terminal CPU/RAM/disk/network graphs over SSH (optional fallback if absent in older repos)
if apt-cache show btop >/dev/null 2>&1; then
  apt-get install -y -qq btop
else
  log_warn "btop package not available in apt repos; pi-ctl top will fall back to htop."
fi

# Install pi-ctl CLI globally
chmod +x "${ROOT_DIR}/bin/pi-ctl"
ln -sfn "${ROOT_DIR}/bin/pi-ctl" /usr/local/bin/pi-ctl
log_ok "Installed terminal dashboard CLI: /usr/local/bin/pi-ctl"

# Configure SSH login MOTD summary
MOTD_FILE="/etc/profile.d/99-pi-bootstrap-motd.sh"
if is_true "${ENABLE_MOTD:-true}"; then
  cat <<'EOF' >"${MOTD_FILE}"
# Show compact Raspberry Pi status card on interactive SSH login
if [ -t 1 ] && [ -n "${SSH_CONNECTION:-}" ] && command -v pi-ctl >/dev/null 2>&1; then
  pi-ctl status --compact
fi
EOF
  chmod 644 "${MOTD_FILE}"
  log_ok "Enabled SSH login status MOTD."
else
  rm -f "${MOTD_FILE}"
  log_info "SSH login MOTD disabled (ENABLE_MOTD=false)."
fi

# Timezone
if [[ -n "${TIMEZONE:-}" ]] && command -v timedatectl >/dev/null 2>&1; then
  log_info "Setting timezone to ${TIMEZONE}"
  timedatectl set-timezone "${TIMEZONE}" || log_warn "Could not set timezone ${TIMEZONE}"
fi

# Optional hostname
if [[ -n "${PI_HOSTNAME:-}" ]] && [[ "$(hostname)" != "${PI_HOSTNAME}" ]]; then
  log_info "Setting hostname to ${PI_HOSTNAME}"
  hostnamectl set-hostname "${PI_HOSTNAME}" || log_warn "Could not set hostname"
  if ! grep -qE "127\.0\.1\.1[[:space:]]+${PI_HOSTNAME}(\s|$)" /etc/hosts; then
    sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t${PI_HOSTNAME}/" /etc/hosts || true
  fi
fi

# Cap systemd journal size to reduce SD card wear
mkdir -p /etc/systemd/journald.conf.d
cat <<'EOF' >/etc/systemd/journald.conf.d/99-pi-bootstrap.conf
[Journal]
SystemMaxUse=100M
RuntimeMaxUse=50M
MaxRetentionSec=14day
EOF
systemctl restart systemd-journald || true

log_ok "Base system & terminal tools setup complete."

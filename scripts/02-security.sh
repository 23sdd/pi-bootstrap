#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck source=scripts/lib.sh
source "${ROOT_DIR}/scripts/lib.sh"
load_env "${ENV_FILE:-${ROOT_DIR}/.env}"
require_root

log_info "[2/4] Configuring basic security..."

export DEBIAN_FRONTEND=noninteractive
SSH_PORT="${SSH_PORT:-22}"

# --- UFW Firewall -------------------------------------------------------------
if is_true "${ENABLE_FIREWALL:-true}"; then
  apt-get install -y -qq ufw

  ufw default deny incoming >/dev/null
  ufw default allow outgoing >/dev/null

  # Always allow SSH before enabling UFW
  ufw allow "${SSH_PORT}/tcp" comment "SSH" >/dev/null

  if is_true "${ENABLE_MONITORING:-false}"; then
    ufw allow "${GRAFANA_PORT:-3000}/tcp" comment "Grafana" >/dev/null
    ufw allow "${PROMETHEUS_PORT:-9090}/tcp" comment "Prometheus" >/dev/null
    ufw allow "${CADVISOR_PORT:-8080}/tcp" comment "cAdvisor" >/dev/null
  fi

  if is_true "${ENABLE_UPTIME:-false}"; then
    ufw allow "${UPTIME_KUMA_PORT:-3001}/tcp" comment "Uptime Kuma" >/dev/null
  fi

  if is_true "${ENABLE_PROXY:-false}"; then
    ufw allow "${PROXY_HTTP_PORT:-80}/tcp" comment "Caddy HTTP" >/dev/null
    ufw allow "${PROXY_HTTPS_PORT:-443}/tcp" comment "Caddy HTTPS" >/dev/null
  fi

  ufw --force enable >/dev/null
  log_ok "UFW firewall enabled."
else
  log_info "Firewall setup skipped (ENABLE_FIREWALL=false)."
fi

# --- Fail2ban -----------------------------------------------------------------
if is_true "${ENABLE_FAIL2BAN:-true}"; then
  apt-get install -y -qq fail2ban
  cat <<EOF >/etc/fail2ban/jail.d/pi-bootstrap.local
[sshd]
enabled = true
port = ${SSH_PORT}
backend = systemd
maxretry = 5
bantime = 1h
findtime = 10m
EOF
  systemctl enable --now fail2ban >/dev/null 2>&1 || true
  systemctl restart fail2ban || true
  log_ok "Fail2ban configured for SSH."
fi

# --- Unattended Security Upgrades ---------------------------------------------
if is_true "${ENABLE_UNATTENDED_UPGRADES:-true}"; then
  apt-get install -y -qq unattended-upgrades
  cat <<'EOF' >/etc/apt/apt.conf.d/20auto-upgrades
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
  log_ok "Automatic security updates enabled."
fi

# --- Optional SSH Hardening ---------------------------------------------------
if is_true "${ENABLE_SSH_HARDENING:-false}"; then
  TARGET_USER="$(detect_target_user)"
  USER_HOME="$(get_user_home "${TARGET_USER}")"
  AUTH_KEYS="${USER_HOME}/.ssh/authorized_keys"

  if [[ -s "${AUTH_KEYS}" ]]; then
    mkdir -p /etc/ssh/sshd_config.d
    cat <<'EOF' >/etc/ssh/sshd_config.d/99-pi-bootstrap.conf
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
EOF
    if sshd -t 2>/dev/null; then
      systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
      log_ok "SSH hardened (password login disabled; key verified at ${AUTH_KEYS})."
    else
      rm -f /etc/ssh/sshd_config.d/99-pi-bootstrap.conf
      log_err "sshd config test failed — reverted SSH hardening."
    fi
  else
    log_warn "Skipping SSH password disable: no SSH keys found at ${AUTH_KEYS} (preventing lockout)."
  fi
else
  log_info "SSH hardening skipped (ENABLE_SSH_HARDENING=false)."
fi

log_ok "Security setup complete."

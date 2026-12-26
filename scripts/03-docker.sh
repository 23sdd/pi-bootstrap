#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck source=scripts/lib.sh
source "${ROOT_DIR}/scripts/lib.sh"
load_env "${ENV_FILE:-${ROOT_DIR}/.env}"
require_root

log_info "[3/4] Setting up Docker Engine & Compose..."

if ! is_true "${ENABLE_DOCKER:-true}"; then
  log_info "Docker installation skipped (ENABLE_DOCKER=false)."
  exit 0
fi

if ! command -v docker >/dev/null 2>&1; then
  log_info "Installing Docker using official get.docker.com script..."
  curl -fsSL https://get.docker.com | sh
else
  log_ok "Docker already installed: $(docker --version)"
fi

if ! docker compose version >/dev/null 2>&1; then
  log_info "Installing docker-compose-plugin..."
  apt-get update -qq
  apt-get install -y -qq docker-compose-plugin
fi

# Configure SD-card friendly log rotation
mkdir -p /etc/docker
DAEMON_JSON="/etc/docker/daemon.json"
if [[ ! -f "${DAEMON_JSON}" ]]; then
  cat <<'EOF' >"${DAEMON_JSON}"
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF
  systemctl restart docker
  log_ok "Configured Docker JSON log rotation (10m x 3)."
else
  log_info "Existing ${DAEMON_JSON} found — leaving untouched."
fi

systemctl enable --now docker >/dev/null 2>&1

# Add invoking user to docker group
TARGET_USER="$(detect_target_user)"
if [[ "${TARGET_USER}" != "root" ]]; then
  usermod -aG docker "${TARGET_USER}"
  log_ok "Added user '${TARGET_USER}' to docker group."
fi

# Create shared Docker network for cross-stack communication (e.g., Caddy -> Grafana)
if ! docker network inspect pi_net >/dev/null 2>&1; then
  docker network create pi_net >/dev/null
  log_ok "Created shared Docker network 'pi_net'."
fi

log_ok "Docker setup complete."

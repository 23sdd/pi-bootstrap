#!/usr/bin/env bash
set -euo pipefail

# Shared logging and helper utilities for pi-bootstrap scripts.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { printf "${BLUE}[INFO]${NC} %s\n" "$*"; }
log_ok()   { printf "${GREEN}[ OK ]${NC} %s\n" "$*"; }
log_warn() { printf "${YELLOW}[WARN]${NC} %s\n" "$*" >&2; }
log_err()  { printf "${RED}[ERR ]${NC} %s\n" "$*" >&2; }

is_true() {
  case "${1:-false}" in
    true|TRUE|1|yes|YES|on|ON) return 0 ;;
    *) return 1 ;;
  esac
}

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    log_err "This script must be run as root (try: sudo ./bootstrap.sh)"
    exit 1
  fi
}

detect_target_user() {
  if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    printf '%s' "${SUDO_USER}"
  else
    printf '%s' "root"
  fi
}

get_user_home() {
  local user="$1"
  getent passwd "${user}" 2>/dev/null | cut -d: -f6 || echo "/root"
}

load_env() {
  local env_file="$1"
  if [[ ! -f "${env_file}" ]]; then
    log_err "Config file not found: ${env_file}"
    log_info "Run: cp .env.example .env && nano .env"
    exit 1
  fi

  set -a
  # shellcheck disable=SC1090
  source "${env_file}"
  set +a
}

get_primary_ip() {
  hostname -I 2>/dev/null | awk '{print $1}' || echo "<pi-ip>"
}

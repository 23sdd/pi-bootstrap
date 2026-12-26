#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
ENV_FILE="${ENV_FILE:-${ROOT_DIR}/.env}"
# shellcheck source=scripts/lib.sh
source "${ROOT_DIR}/scripts/lib.sh"
load_env "${ENV_FILE}"

MODE="${1:-up}"

ENABLED_STACKS=()
if is_true "${ENABLE_MONITORING:-false}"; then
  ENABLED_STACKS+=("monitoring")
fi
if is_true "${ENABLE_UPTIME:-false}"; then
  ENABLED_STACKS+=("uptime")
fi
if is_true "${ENABLE_PROXY:-false}"; then
  ENABLED_STACKS+=("proxy")
fi

if [[ "${#ENABLED_STACKS[@]}" -eq 0 ]]; then
  log_info "[4/4] No web Docker stacks enabled (PROFILE=${PROFILE:-lite}) — terminal monitoring ready via 'pi-ctl'."
  exit 0
fi

if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  log_err "Docker is not installed or running, but web stacks are enabled: ${ENABLED_STACKS[*]}"
  exit 1
fi

run_stack() {
  local name="$1"
  local compose_file="${ROOT_DIR}/stacks/${name}/docker-compose.yml"

  if [[ ! -f "${compose_file}" ]]; then
    log_warn "Compose file not found for stack '${name}': ${compose_file}"
    return 0
  fi

  case "${MODE}" in
    up)
      log_info "Starting stack: ${name}"
      docker compose --env-file "${ENV_FILE}" -f "${compose_file}" -p "pi-${name}" up -d --remove-orphans
      log_ok "Stack '${name}' is up."
      ;;
    down)
      log_info "Stopping stack: ${name}"
      docker compose --env-file "${ENV_FILE}" -f "${compose_file}" -p "pi-${name}" down
      log_ok "Stack '${name}' stopped."
      ;;
    update)
      log_info "Updating stack: ${name}"
      docker compose --env-file "${ENV_FILE}" -f "${compose_file}" -p "pi-${name}" pull
      docker compose --env-file "${ENV_FILE}" -f "${compose_file}" -p "pi-${name}" up -d --remove-orphans
      log_ok "Stack '${name}' updated."
      ;;
    status)
      echo ""
      log_info "Stack: ${name}"
      docker compose --env-file "${ENV_FILE}" -f "${compose_file}" -p "pi-${name}" ps
      ;;
    *)
      log_err "Unknown stack mode: ${MODE}"
      exit 1
      ;;
  esac
}

if [[ "${MODE}" == "up" || "${MODE}" == "update" ]]; then
  if ! docker network inspect pi_net >/dev/null 2>&1; then
    docker network create pi_net >/dev/null
  fi
fi

log_info "[4/4] Managing Docker stacks (mode: ${MODE})..."
for stack in "${ENABLED_STACKS[@]}"; do
  run_stack "${stack}"
done

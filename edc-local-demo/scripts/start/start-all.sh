#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing command: $1" >&2; exit 1; }
}

check_port_free() {
  local port="$1"
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "Port $port is already in use" >&2
    exit 1
  fi
}

require_cmd java
require_cmd lsof
require_cmd tail

wait_for_port() {
  local port="$1"
  local name="$2"
  local timeout_s="${3:-30}"
  local start
  start="$(date +%s)"

  while true; do
    if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
      echo "$name: listening on $port"
      return 0
    fi
    local now
    now="$(date +%s)"
    if (( now - start >= timeout_s )); then
      echo "$name: timed out waiting for port $port" >&2
      return 1
    fi
    sleep 0.2
  done
}

# Fail fast if ports are already bound.
check_port_free 8181
check_port_free 9191
check_port_free 9192
check_port_free 9193
check_port_free 9291
check_port_free 9292
check_port_free 9293

# Start order: Provider -> Federated Catalog -> Consumer
"$DEMO_ROOT/scripts/start/start-provider.sh"
wait_for_port 9191 "provider(management)" 30 || { tail -n 80 "$LOG_PROVIDER" || true; exit 1; }
wait_for_port 9193 "provider(protocol)" 30 || { tail -n 80 "$LOG_PROVIDER" || true; exit 1; }

"$DEMO_ROOT/scripts/start/start-federated-catalog.sh"
wait_for_port 8181 "federated-catalog(catalog)" 30 || { tail -n 80 "$LOG_FC" || true; exit 1; }

"$DEMO_ROOT/scripts/start/start-consumer.sh"
wait_for_port 9291 "consumer(management)" 30 || { tail -n 80 "$LOG_CONSUMER" || true; exit 1; }
wait_for_port 9293 "consumer(protocol)" 30 || { tail -n 80 "$LOG_CONSUMER" || true; exit 1; }

cat <<MSG

All components started.

PIDs:
- provider:          $PID_PROVIDER
- federated-catalog: $PID_FC
- consumer:          $PID_CONSUMER

Logs:
- provider:          $LOG_PROVIDER
- federated-catalog: $LOG_FC
- consumer:          $LOG_CONSUMER

Next:
- See verification plan: $DEMO_ROOT/docs/verification/verification-plan.md
MSG



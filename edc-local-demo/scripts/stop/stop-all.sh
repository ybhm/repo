#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

stop_by_pidfile() {
  local pidfile="$1"
  local name="$2"

  if [[ ! -f "$pidfile" ]]; then
    echo "$name: no pidfile ($pidfile)"
    return 0
  fi

  local pid
  pid="$(cat "$pidfile" || true)"
  if [[ -z "$pid" ]]; then
    echo "$name: empty pidfile"
    rm -f "$pidfile"
    return 0
  fi

  if kill -0 "$pid" 2>/dev/null; then
    echo "$name: stopping pid=$pid"
    kill "$pid" || true
    for _ in {1..30}; do
      if kill -0 "$pid" 2>/dev/null; then
        sleep 0.2
      else
        break
      fi
    done
    if kill -0 "$pid" 2>/dev/null; then
      echo "$name: still running, force killing pid=$pid"
      kill -9 "$pid" || true
    fi
  else
    echo "$name: pid $pid not running"
  fi

  rm -f "$pidfile"
}

# Stop in reverse order (consumer -> fc -> provider)
stop_by_pidfile "$PID_CONSUMER" "consumer"
stop_by_pidfile "$PID_FC" "federated-catalog"
stop_by_pidfile "$PID_PROVIDER" "provider"



#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLEAN=false

if [[ "${1:-}" == "--clean" ]]; then
  CLEAN=true
fi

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
    # best-effort wait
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

stop_by_pidfile "$ROOT_DIR/consumer/data/consumer.pid" "consumer"
stop_by_pidfile "$ROOT_DIR/provider/data/provider.pid" "provider"
stop_by_pidfile "$ROOT_DIR/federated-catalog/data/fc.pid" "federated-catalog"

if $CLEAN; then
  echo "Cleaning logs..."
  rm -f "$ROOT_DIR"/*/logs/*.log 2>/dev/null || true
fi

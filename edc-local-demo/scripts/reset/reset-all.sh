#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

KEEP_LOGS=true
if [[ "${1:-}" == "--purge-logs" ]]; then
  KEEP_LOGS=false
fi

"$DEMO_ROOT/scripts/stop/stop-all.sh" || true

echo "Resetting runtime state under $DEMO_ROOT/runtime/*/data ..."
rm -f "$RUNTIME_PROVIDER/data/"* 2>/dev/null || true
rm -f "$RUNTIME_CONSUMER/data/"* 2>/dev/null || true
rm -f "$RUNTIME_FC/data/"* 2>/dev/null || true

if ! $KEEP_LOGS; then
  echo "Purging logs under $DEMO_ROOT/runtime/*/logs ..."
  rm -f "$RUNTIME_PROVIDER/logs/"* 2>/dev/null || true
  rm -f "$RUNTIME_CONSUMER/logs/"* 2>/dev/null || true
  rm -f "$RUNTIME_FC/logs/"* 2>/dev/null || true
fi

echo "Reset complete."



#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

if [[ -f "$PID_PROVIDER" ]] && kill -0 "$(cat "$PID_PROVIDER")" 2>/dev/null; then
  echo "Provider already running (pid=$(cat "$PID_PROVIDER"))"
  exit 0
fi

mkdir -p "$RUNTIME_PROVIDER/data" "$RUNTIME_PROVIDER/logs"

if [[ ! -f "$PROVIDER_JAR" ]]; then
  echo "Missing Provider jar: $PROVIDER_JAR" >&2
  exit 1
fi
if [[ ! -f "$CFG_PROVIDER" ]]; then
  echo "Missing Provider config: $CFG_PROVIDER" >&2
  exit 1
fi

(
  cd "$RUNTIME_PROVIDER"
  nohup java \
    -Dedc.fs.config="$CFG_PROVIDER" \
    -jar "$PROVIDER_JAR" \
    >"$LOG_PROVIDER" 2>&1 &
  echo $! > "$PID_PROVIDER"
)

echo "Provider started (pid=$(cat "$PID_PROVIDER"))"
echo "- Ports: 9191 (management), 9192 (control), 9193 (protocol)"



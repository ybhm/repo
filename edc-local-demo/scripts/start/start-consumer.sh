#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

if [[ -f "$PID_CONSUMER" ]] && kill -0 "$(cat "$PID_CONSUMER")" 2>/dev/null; then
  echo "Consumer already running (pid=$(cat "$PID_CONSUMER"))"
  exit 0
fi

mkdir -p "$RUNTIME_CONSUMER/data" "$RUNTIME_CONSUMER/logs"

if [[ ! -f "$CONSUMER_JAR" ]]; then
  echo "Missing Consumer jar: $CONSUMER_JAR" >&2
  exit 1
fi
if [[ ! -f "$CFG_CONSUMER" ]]; then
  echo "Missing Consumer config: $CFG_CONSUMER" >&2
  exit 1
fi

(
  cd "$RUNTIME_CONSUMER"
  nohup java \
    -Dedc.fs.config="$CFG_CONSUMER" \
    -jar "$CONSUMER_JAR" \
    >"$LOG_CONSUMER" 2>&1 &
  echo $! > "$PID_CONSUMER"
)

echo "Consumer started (pid=$(cat "$PID_CONSUMER"))"
echo "- Ports: 9291 (management), 9292 (control), 9293 (protocol)"



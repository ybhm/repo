#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JAR="$ROOT_DIR/lib/demo-connector.jar"
CFG="$ROOT_DIR/config/consumer.yaml"
PIDFILE="$ROOT_DIR/data/consumer.pid"
LOGFILE="$ROOT_DIR/logs/consumer.log"

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "Consumer already running (pid=$(cat "$PIDFILE"))"
  exit 0
fi

mkdir -p "$ROOT_DIR/data" "$ROOT_DIR/logs"

nohup java \
  -Dedc.fs.config="$CFG" \
  -jar "$JAR" \
  >"$LOGFILE" 2>&1 &

echo $! > "$PIDFILE"
echo "Consumer started (pid=$(cat "$PIDFILE"))"
echo "- Management: http://localhost:9291/api/management"
echo "- Control:     http://localhost:9292/api/control"
echo "- Protocol:    http://localhost:9293/protocol"

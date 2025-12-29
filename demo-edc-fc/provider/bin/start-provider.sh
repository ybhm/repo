#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JAR="$ROOT_DIR/lib/demo-connector.jar"
CFG="$ROOT_DIR/config/provider.yaml"
PIDFILE="$ROOT_DIR/data/provider.pid"
LOGFILE="$ROOT_DIR/logs/provider.log"

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "Provider already running (pid=$(cat "$PIDFILE"))"
  exit 0
fi

mkdir -p "$ROOT_DIR/data" "$ROOT_DIR/logs"

nohup java \
  -Dedc.fs.config="$CFG" \
  -jar "$JAR" \
  >"$LOGFILE" 2>&1 &

echo $! > "$PIDFILE"
echo "Provider started (pid=$(cat "$PIDFILE"))"
echo "- Management: http://localhost:9191/api/management"
echo "- Control:     http://localhost:9192/api/control"
echo "- Protocol:    http://localhost:9193/protocol"

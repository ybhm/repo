#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CFG="$ROOT_DIR/config/fc.yaml"
PIDFILE="$ROOT_DIR/data/fc.pid"
LOGFILE="$ROOT_DIR/logs/fc.log"

FC_JAR="$ROOT_DIR/lib/fc-mocked.jar"

# Extra libs are required for SQL TargetNodeDirectory + H2
CP="$FC_JAR:$ROOT_DIR/lib/*"

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "FederatedCatalog already running (pid=$(cat "$PIDFILE"))"
  exit 0
fi

mkdir -p "$ROOT_DIR/data" "$ROOT_DIR/logs"

nohup java \
  -Dedc.fs.config="$CFG" \
  -cp "$CP" \
  org.eclipse.edc.boot.system.runtime.BaseRuntime \
  >"$LOGFILE" 2>&1 &

echo $! > "$PIDFILE"
echo "FederatedCatalog started (pid=$(cat "$PIDFILE"))"
echo "- Query API: http://localhost:8181/api/catalog"

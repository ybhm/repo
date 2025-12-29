#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

if [[ -f "$PID_FC" ]] && kill -0 "$(cat "$PID_FC")" 2>/dev/null; then
  echo "Federated Catalog already running (pid=$(cat "$PID_FC"))"
  exit 0
fi

mkdir -p "$RUNTIME_FC/data" "$RUNTIME_FC/logs"

if [[ ! -f "$FC_JAR" ]]; then
  echo "Missing Federated Catalog jar: $FC_JAR" >&2
  exit 1
fi
if [[ ! -f "$CFG_FC" ]]; then
  echo "Missing Federated Catalog config: $CFG_FC" >&2
  exit 1
fi

# Default: start as BaseRuntime with classpath glob (common for FC setups).
CP="$FC_JAR:$FC_CP_GLOB"
if [[ -n "${FC_PG_JDBC_JAR:-}" ]]; then
  CP="$CP:$FC_PG_JDBC_JAR"
fi

(
  cd "$RUNTIME_FC"
  nohup java \
    -Dedc.fs.config="$CFG_FC" \
    -cp "$CP" \
    "$FC_MAIN_CLASS" \
    >"$LOG_FC" 2>&1 &
  echo $! > "$PID_FC"
)

echo "Federated Catalog started (pid=$(cat "$PID_FC"))"
echo "- Port: 8181"



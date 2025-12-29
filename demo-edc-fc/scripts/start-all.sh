#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

require_file() {
  local f="$1"
  if [[ ! -f "$f" ]]; then
    echo "Missing file: $f" >&2
    exit 1
  fi
}

check_port_free() {
  local port="$1"
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "Port $port is already in use" >&2
    exit 1
  fi
}

command -v java >/dev/null 2>&1 || { echo "java not found" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl not found" >&2; exit 1; }
command -v lsof >/dev/null 2>&1 || { echo "lsof not found" >&2; exit 1; }

require_file "$ROOT_DIR/provider/lib/demo-connector.jar"
require_file "$ROOT_DIR/consumer/lib/demo-connector.jar"
require_file "$ROOT_DIR/federated-catalog/lib/fc-mocked.jar"
require_file "$ROOT_DIR/federated-catalog/lib/h2-2.4.240.jar"
require_file "$ROOT_DIR/federated-catalog/lib/target-node-directory-sql-0.16.0-SNAPSHOT.jar"

# provider
check_port_free 9191
check_port_free 9192
check_port_free 9193
# consumer
check_port_free 9291
check_port_free 9292
check_port_free 9293
# fc
check_port_free 8181

"$ROOT_DIR/provider/bin/start-provider.sh"

# give provider a moment to bind ports (logs will show full readiness)
sleep 1

"$ROOT_DIR/federated-catalog/bin/start-fc.sh"

# FC will crawl periodically, but start consumer after FC is up
sleep 1

"$ROOT_DIR/consumer/bin/start-consumer.sh"

cat <<'MSG'

Next steps:
- Bootstrap provider (asset/policy/contract):
  ./demo-edc-fc/scripts/bootstrap-provider.sh

- Query FC aggregated catalog (poll until demo-asset appears):
  curl -sS -X POST "http://localhost:8181/api/catalog/v1alpha/catalog/query?flatten=true" \
    -H "Content-Type: application/json" \
    --data-binary "{\"@context\":{\"@vocab\":\"https://w3id.org/edc/v0.0.1/ns/\"},\"@type\":\"QuerySpec\"}" | jq .

- Or run the scripted verification (bootstrap + poll):
  ./demo-edc-fc/scripts/verify.sh

- Stop everything:
  ./demo-edc-fc/scripts/stop-all.sh
MSG

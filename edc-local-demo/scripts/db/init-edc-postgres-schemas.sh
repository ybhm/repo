#!/usr/bin/env bash
set -euo pipefail

# Initialize *actual* EDC SQL store schemas in PostgreSQL by applying the official schema SQL files
# shipped in this repo (under Connector-main/ and federated-catalog/).
#
# This creates three Postgres schemas inside the target database:
# - provider
# - consumer
# - fc
#
# and applies the relevant EDC tables into each schema using `search_path`.
#
# Requires env vars (no guessing):
# - PGHOST (default: localhost)
# - PGPORT (default: 5432)
# - PGDATABASE (default: demoDB_EDC)
# - PGUSER (required)
# - PGPASSWORD (required, or rely on ~/.pgpass and omit PGPASSWORD here)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
DEMO_ROOT="$ROOT/edc-local-demo"

export PGHOST="${PGHOST:-localhost}"
export PGPORT="${PGPORT:-5432}"
export PGDATABASE="${PGDATABASE:-demoDB_EDC}"

if [[ -z "${PGUSER:-}" ]]; then
  echo "Missing PGUSER" >&2
  exit 2
fi
if [[ -z "${PGPASSWORD:-}" ]]; then
  echo "Missing PGPASSWORD. Set PGPASSWORD or configure ~/.pgpass for non-interactive auth." >&2
  exit 2
fi

command -v psql >/dev/null 2>&1 || { echo "psql not found" >&2; exit 2; }

apply_schema_file() {
  local schema="$1"
  local file="$2"

  if [[ ! -f "$file" ]]; then
    echo "Missing schema file: $file" >&2
    exit 2
  fi

  echo "-> schema=$schema file=$(realpath "$file")"
  # Apply within schema by setting search_path.
  psql -v ON_ERROR_STOP=1 \
    -c "CREATE SCHEMA IF NOT EXISTS \"$schema\";" \
    -c "SET search_path TO \"$schema\";" \
    -f "$file" >/dev/null
}

echo "Initializing EDC SQL schemas in Postgres..."
echo "- host: $PGHOST"
echo "- port: $PGPORT"
echo "- db:   $PGDATABASE"
echo "- user: $PGUSER"
echo

# --- Control-plane stores (provider + consumer) ---
CP_ASSET="$ROOT/Connector-main/extensions/control-plane/store/sql/asset-index-sql/src/main/resources/asset-index-schema.sql"
CP_POLICY="$ROOT/Connector-main/extensions/control-plane/store/sql/policy-definition-store-sql/src/main/resources/policy-definition-schema.sql"
CP_CONTRACT_DEF="$ROOT/Connector-main/extensions/control-plane/store/sql/contract-definition-store-sql/src/main/resources/contract-definition-schema.sql"
CP_NEGOTIATION="$ROOT/Connector-main/extensions/control-plane/store/sql/contract-negotiation-store-sql/src/main/resources/contract-negotiation-schema.sql"
CP_TRANSFER="$ROOT/Connector-main/extensions/control-plane/store/sql/transfer-process-store-sql/src/main/resources/transfer-process-schema.sql"
CP_EDR_INDEX="$ROOT/Connector-main/extensions/common/store/sql/edr-index-sql/src/main/resources/edr-index-schema.sql"
CP_PARTICIPANT_CONTEXT="$ROOT/Connector-main/extensions/control-plane/store/sql/participantcontext-store-sql/src/main/resources/participant-context-schema.sql"
CP_PARTICIPANT_CONTEXT_CFG="$ROOT/Connector-main/extensions/control-plane/store/sql/participantcontext-config-store-sql/src/main/resources/participant-context-config-schema.sql"
DP_SELECTOR_INSTANCE="$ROOT/Connector-main/extensions/data-plane-selector/store/sql/data-plane-instance-store-sql/src/main/resources/dataplane-instance-schema.sql"
POLICY_MONITOR_SCHEMA="$ROOT/Connector-main/extensions/policy-monitor/store/sql/policy-monitor-store-sql/src/main/resources/policy-monitor-schema.sql"

echo "Applying Provider schema..."
apply_schema_file provider "$CP_PARTICIPANT_CONTEXT"
apply_schema_file provider "$CP_PARTICIPANT_CONTEXT_CFG"
apply_schema_file provider "$CP_ASSET"
apply_schema_file provider "$CP_POLICY"
apply_schema_file provider "$CP_CONTRACT_DEF"
apply_schema_file provider "$CP_NEGOTIATION"
apply_schema_file provider "$CP_TRANSFER"
apply_schema_file provider "$CP_EDR_INDEX"
apply_schema_file provider "$DP_SELECTOR_INSTANCE"
apply_schema_file provider "$POLICY_MONITOR_SCHEMA"

echo
echo "Applying Consumer schema..."
apply_schema_file consumer "$CP_PARTICIPANT_CONTEXT"
apply_schema_file consumer "$CP_PARTICIPANT_CONTEXT_CFG"
apply_schema_file consumer "$CP_ASSET"
apply_schema_file consumer "$CP_POLICY"
apply_schema_file consumer "$CP_CONTRACT_DEF"
apply_schema_file consumer "$CP_NEGOTIATION"
apply_schema_file consumer "$CP_TRANSFER"
apply_schema_file consumer "$CP_EDR_INDEX"
apply_schema_file consumer "$DP_SELECTOR_INSTANCE"
apply_schema_file consumer "$POLICY_MONITOR_SCHEMA"

# --- Federated Catalog store (target node directory) ---
FC_TARGET_NODE="$ROOT/federated-catalog/extensions/store/sql/target-node-directory-sql/src/main/resources/target-node-directory-schema.sql"
echo
echo "Applying Federated Catalog schema..."
apply_schema_file fc "$FC_TARGET_NODE"

echo
echo "Done. Verifying key tables exist..."
psql -v ON_ERROR_STOP=1 -c "SELECT nspname AS schema, count(*) AS tables FROM pg_tables JOIN pg_namespace n ON n.oid = pg_tables.schemaname::regnamespace GROUP BY nspname HAVING nspname IN ('provider','consumer','fc') ORDER BY nspname;" || true

echo
echo "Provider tables (sample):"
psql -v ON_ERROR_STOP=1 -c "SELECT tablename FROM pg_tables WHERE schemaname='provider' ORDER BY tablename LIMIT 50;"
echo
echo "Consumer tables (sample):"
psql -v ON_ERROR_STOP=1 -c "SELECT tablename FROM pg_tables WHERE schemaname='consumer' ORDER BY tablename LIMIT 50;"
echo
echo "FC tables (sample):"
psql -v ON_ERROR_STOP=1 -c "SELECT tablename FROM pg_tables WHERE schemaname='fc' ORDER BY tablename LIMIT 50;"



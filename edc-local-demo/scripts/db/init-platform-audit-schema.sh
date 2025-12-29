#!/usr/bin/env bash
set -euo pipefail

# Initialize the "platform" governance + audit schema in Postgres.
#
# This schema is intentionally minimal and stores only:
# - directory participant identifiers (participant_id, connector_did, dsp_url)
# - catalog/transaction/compliance hashes and small provenance metadata
# - an append-only hash chain (blockchain-style anchoring, off-chain)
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

SCHEMA_FILE="$DEMO_ROOT/db/platform-audit-schema.sql"
if [[ ! -f "$SCHEMA_FILE" ]]; then
  echo "Missing schema file: $SCHEMA_FILE" >&2
  exit 2
fi

echo "Initializing platform audit schema..."
echo "- host: $PGHOST"
echo "- port: $PGPORT"
echo "- db:   $PGDATABASE"
echo "- user: $PGUSER"
echo

psql -v ON_ERROR_STOP=1 -f "$SCHEMA_FILE"

echo
echo "Done. Platform schema tables:"
psql -v ON_ERROR_STOP=1 -c "select schemaname, tablename from pg_tables where schemaname='platform' order by tablename;"

#!/usr/bin/env bash
set -euo pipefail

# Initialize the platform governance/audit schema in PostgreSQL.
#
# Requires env vars (no guessing):
# - PGHOST (default: localhost)
# - PGPORT (default: 5432)
# - PGDATABASE (default: demoDB_EDC)
# - PGUSER (required)
# - PGPASSWORD (required, or rely on ~/.pgpass and omit PGPASSWORD here)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SQL_FILE="$ROOT/edc-local-demo/db/platform-audit-schema.sql"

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
if [[ ! -f "$SQL_FILE" ]]; then
  echo "Missing SQL file: $SQL_FILE" >&2
  exit 2
fi

echo "Initializing platform audit schema in Postgres..."
psql -v ON_ERROR_STOP=1 -f "$SQL_FILE"
echo "Done."



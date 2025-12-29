#!/usr/bin/env bash
set -euo pipefail

# Non-interactive initializer for the demo PostgreSQL database.
#
# Requires env vars (do not guess credentials):
# - PGHOST (default: localhost)
# - PGPORT (default: 5432)
# - PGDATABASE (default: demoDB_EDC)
# - PGUSER (required)
# - PGPASSWORD (required, or rely on ~/.pgpass and omit)

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SQL_FILE="${SQL_FILE:-$DEMO_ROOT/db/init-demoDB_EDC.sql}"

export PGHOST="${PGHOST:-localhost}"
export PGPORT="${PGPORT:-5432}"
export PGDATABASE="${PGDATABASE:-demoDB_EDC}"

if [[ -z "${PGUSER:-}" ]]; then
  echo "Missing PGUSER. Set PGUSER to your local postgres user." >&2
  exit 2
fi

if [[ -z "${PGPASSWORD:-}" ]]; then
  echo "Missing PGPASSWORD. Set PGPASSWORD or configure ~/.pgpass for non-interactive auth." >&2
  exit 2
fi

if [[ ! -f "$SQL_FILE" ]]; then
  echo "Missing SQL file: $SQL_FILE" >&2
  exit 2
fi

command -v psql >/dev/null 2>&1 || { echo "psql not found" >&2; exit 2; }

echo "Initializing PostgreSQL demo DB..."
echo "- host: $PGHOST"
echo "- port: $PGPORT"
echo "- db:   $PGDATABASE"
echo "- user: $PGUSER"
echo "- sql:  $SQL_FILE"
echo

psql -v ON_ERROR_STOP=1 -f "$SQL_FILE"



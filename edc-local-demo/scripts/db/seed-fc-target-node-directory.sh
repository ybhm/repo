#!/usr/bin/env bash
set -euo pipefail

# Seed Federated Catalog target node directory in Postgres schema `fc`.
#
# Writes into: fc.edc_target_node_directory
#
# The FC runtime uses this directory to know which connectors to crawl.
# This replaces the old H2-based `fc-seed.sql`.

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

# Demo defaults (override if needed)
PROVIDER_ID="${PROVIDER_ID:-provider}"
PROVIDER_DSP_URL="${PROVIDER_DSP_URL:-http://localhost:9193/protocol/2025-1}"
SUPPORTED_PROTOCOLS_JSON="${SUPPORTED_PROTOCOLS_JSON:-[\"dataspace-protocol-http:2025-1\"]}"

psql -v ON_ERROR_STOP=1 <<SQL
INSERT INTO fc.edc_target_node_directory (id, name, target_url, supported_protocols)
VALUES ('${PROVIDER_ID}', '${PROVIDER_ID}', '${PROVIDER_DSP_URL}', '${SUPPORTED_PROTOCOLS_JSON}'::json)
ON CONFLICT (id) DO UPDATE
SET name = EXCLUDED.name,
    target_url = EXCLUDED.target_url,
    supported_protocols = EXCLUDED.supported_protocols;
SQL

echo "fc.edc_target_node_directory:"
psql -v ON_ERROR_STOP=1 -c "select id, name, target_url, supported_protocols from fc.edc_target_node_directory order by id;"

#!/usr/bin/env bash
set -euo pipefail

# Seed Federated Catalog target node directory into Postgres schema `fc`.
#
# Requires env vars (no guessing):
# - PGHOST (default: localhost)
# - PGPORT (default: 5432)
# - PGDATABASE (default: demoDB_EDC)
# - PGUSER (required)
# - PGPASSWORD (required, or rely on ~/.pgpass and omit PGPASSWORD here)
#
# This script is intentionally minimal: it only ensures the Provider connector is present
# as a crawl target. Add more participants as needed.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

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

echo "Seeding fc.edc_target_node_directory..."

psql -v ON_ERROR_STOP=1 <<'SQL'
BEGIN;
SET search_path TO "fc";

INSERT INTO edc_target_node_directory (id, name, target_url, supported_protocols)
VALUES ('provider', 'provider', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::json)
ON CONFLICT (id) DO UPDATE
SET name = EXCLUDED.name,
    target_url = EXCLUDED.target_url,
    supported_protocols = EXCLUDED.supported_protocols;

COMMIT;

SELECT id, name, target_url, supported_protocols
FROM edc_target_node_directory
ORDER BY id;
SQL

echo "Done."



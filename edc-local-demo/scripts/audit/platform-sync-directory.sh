#!/usr/bin/env bash
set -euo pipefail

# Platform "neutral directory aggregator" seeding (demo-grade).
#
# Inserts/updates platform.participant_directory with minimal participant metadata:
# - participant_id
# - connector_did
# - dsp_url
#
# NOTE:
# - This script does not grant the platform any ability to read raw data.
# - It stores only identifiers and protocol endpoints needed for discovery/audit provenance.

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

# Demo defaults (override via env as needed)
PROVIDER_ID="${PROVIDER_ID:-provider}"
CONSUMER_ID="${CONSUMER_ID:-consumer}"
PROVIDER_DID="${PROVIDER_DID:-did:web:localhost%3A9193}"
CONSUMER_DID="${CONSUMER_DID:-did:web:localhost%3A9293}"
PROVIDER_DSP_URL="${PROVIDER_DSP_URL:-http://localhost:9193/protocol/2025-1}"
CONSUMER_DSP_URL="${CONSUMER_DSP_URL:-http://localhost:9293/protocol/2025-1}"

psql -v ON_ERROR_STOP=1 <<SQL
INSERT INTO platform.participant_directory (participant_id, connector_did, dsp_url)
VALUES ('${PROVIDER_ID}', '${PROVIDER_DID}', '${PROVIDER_DSP_URL}')
ON CONFLICT (participant_id) DO UPDATE
SET connector_did = EXCLUDED.connector_did,
    dsp_url = EXCLUDED.dsp_url;

INSERT INTO platform.participant_directory (participant_id, connector_did, dsp_url)
VALUES ('${CONSUMER_ID}', '${CONSUMER_DID}', '${CONSUMER_DSP_URL}')
ON CONFLICT (participant_id) DO UPDATE
SET connector_did = EXCLUDED.connector_did,
    dsp_url = EXCLUDED.dsp_url;
SQL

echo "platform.participant_directory upserted:"
psql -v ON_ERROR_STOP=1 -c "select participant_id, connector_did, dsp_url, created_at from platform.participant_directory order by participant_id;"



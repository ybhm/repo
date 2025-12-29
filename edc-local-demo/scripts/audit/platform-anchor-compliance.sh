#!/usr/bin/env bash
set -euo pipefail

# Policy compliance proof anchoring (demo-grade).
#
# Inputs:
# - participant id (e.g., provider|consumer)
# - transfer process id (string)
# - path to log file to hash
#
# The script:
# - Computes a SHA-256 hash of the specified log file contents
# - Stores only the hash in the platform audit chain (no raw logs stored)
#
# Note: This is a minimal proof mechanism; in a refined version you would hash
# scoped log slices with correlation IDs and structured log formats.

participant_id="${1:-}"
transfer_process_id="${2:-}"
log_file="${3:-}"

if [[ -z "$participant_id" || -z "$transfer_process_id" || -z "$log_file" ]]; then
  echo "Usage: $0 <participant_id> <transfer_process_id> <log_file>" >&2
  exit 2
fi

if [[ ! -f "$log_file" ]]; then
  echo "Missing log file: $log_file" >&2
  exit 2
fi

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

command -v shasum >/dev/null 2>&1 || { echo "shasum not found" >&2; exit 2; }
command -v psql >/dev/null 2>&1 || { echo "psql not found" >&2; exit 2; }

log_hash="$(shasum -a 256 "$log_file" | awk '{print $1}')"

payload_ref="compliance-${participant_id}-${transfer_process_id}"

# Store proof row (platform stores only hashes + minimal references; no raw logs)
psql -v ON_ERROR_STOP=1 -c "
  INSERT INTO platform.compliance_proof (proof_id, participant_id, transfer_process_id, log_hash, meta)
  VALUES ('$payload_ref', '$participant_id', '$transfer_process_id', '$log_hash', '{}'::jsonb)
  ON CONFLICT (proof_id) DO UPDATE
  SET log_hash = EXCLUDED.log_hash,
      created_at = now();
"

# Reuse the platform chain as the immutable anchor. Store no raw logs.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
"$ROOT/scripts/audit/platform-anchor.sh" "compliance" "$payload_ref" "$log_hash"

echo "compliance_anchor: participant=$participant_id transfer=$transfer_process_id log_hash=$log_hash file=$log_file"



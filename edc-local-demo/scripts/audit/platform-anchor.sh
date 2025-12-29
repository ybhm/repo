#!/usr/bin/env bash
set -euo pipefail

# Minimal "blockchain-style" audit anchoring:
# - The platform stores payload hashes and maintains an append-only hash chain in Postgres.
# - This is NOT on-chain execution, and does NOT include raw data or full transaction details.
#
# Usage:
#   platform-anchor.sh <payload_type> <payload_ref> <payload_hash>
#
# Example:
#   platform-anchor.sh transaction agr-123 0123abcd...

payload_type="${1:-}"
payload_ref="${2:-}"
payload_hash="${3:-}"

if [[ -z "$payload_type" || -z "$payload_ref" || -z "$payload_hash" ]]; then
  echo "Usage: $0 <payload_type> <payload_ref> <payload_hash>" >&2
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

command -v psql >/dev/null 2>&1 || { echo "psql not found" >&2; exit 2; }
command -v shasum >/dev/null 2>&1 || { echo "shasum not found" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 2; }

# Optional local "ledger file" (append-only) to make the audit chain inspectable even without DB queries.
# This is a demo-grade stand-in for an external immutable ledger.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LEDGER_FILE="${LEDGER_FILE:-$ROOT/runtime/platform/data/audit-ledger.ndjson}"

# Fetch previous chain hash (or null)
prev_chain_hash="$(psql -tA -v ON_ERROR_STOP=1 -c "select chain_hash from platform.audit_anchor_chain order by anchor_seq desc limit 1;" | tr -d '[:space:]')"

if [[ -z "$prev_chain_hash" ]]; then
  prev_chain_hash="GENESIS"
fi

chain_hash="$(printf '%s|%s' "$prev_chain_hash" "$payload_hash" | shasum -a 256 | awk '{print $1}')"

psql -v ON_ERROR_STOP=1 <<SQL
INSERT INTO platform.audit_anchor_chain (prev_chain_hash, payload_hash, chain_hash, payload_type, payload_ref)
VALUES ('${prev_chain_hash}', '${payload_hash}', '${chain_hash}', '${payload_type}', '${payload_ref}');
SQL

mkdir -p "$(dirname "$LEDGER_FILE")"
printf '%s\n' "$(python3 - <<PY
import json, time
print(json.dumps({
  "tsMillis": int(time.time() * 1000),
  "payloadType": "$payload_type",
  "payloadRef": "$payload_ref",
  "payloadHash": "$payload_hash",
  "prevChainHash": "$prev_chain_hash",
  "chainHash": "$chain_hash"
}, ensure_ascii=False))
PY
)" >>"$LEDGER_FILE" || true

echo "anchored: type=$payload_type ref=$payload_ref payload_hash=$payload_hash chain_hash=$chain_hash prev=$prev_chain_hash"



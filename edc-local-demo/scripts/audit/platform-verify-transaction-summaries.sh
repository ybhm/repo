#!/usr/bin/env bash
set -euo pipefail

# Platform-side transaction verification (three-party consensus, demo-grade).
#
# Inputs:
# - provider summary JSON file (output of connector-generate-transaction-summary.sh provider ...)
# - consumer summary JSON file (output of connector-generate-transaction-summary.sh consumer ...)
#
# Behavior:
# - Canonicalizes both summaries, computes summary hashes, verifies equality
# - Stores summaries in platform.transaction_summary
# - Stores verified facts in platform.transaction_record (VERIFIED/MISMATCH)
# - Anchors only the transaction_record hash in platform.audit_anchor_chain (+ optional ledger file)

provider_file="${1:-}"
consumer_file="${2:-}"

if [[ -z "$provider_file" || -z "$consumer_file" ]]; then
  echo "Usage: $0 <provider_summary.json> <consumer_summary.json>" >&2
  exit 2
fi
if [[ ! -f "$provider_file" || ! -f "$consumer_file" ]]; then
  echo "Missing input file(s): provider=$provider_file consumer=$consumer_file" >&2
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
command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 2; }

python_out="$(python3 - "$provider_file" "$consumer_file" <<'PY'
import json, sys, hashlib
provider_path = sys.argv[1]
consumer_path = sys.argv[2]
with open(provider_path, "r", encoding="utf-8") as f:
  provider = json.load(f)
with open(consumer_path, "r", encoding="utf-8") as f:
  consumer = json.load(f)

def canon_hash(d):
  canon = json.dumps(d, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
  return canon, hashlib.sha256(canon.encode("utf-8")).hexdigest()

# Recompute canonical summary hash ignoring any provided summaryHash field
provider_core = dict(provider); provider_core.pop("summaryHash", None)
consumer_core = dict(consumer); consumer_core.pop("summaryHash", None)

_, provider_hash = canon_hash(provider_core)
_, consumer_hash = canon_hash(consumer_core)

status = "VERIFIED" if provider_hash == consumer_hash else "MISMATCH"

# Use consumer as reference for stable fields (must match in VERIFIED case)
agreement_id = consumer_core.get("agreementId") or ""
asset_id = consumer_core.get("assetId") or ""
policy_hash = consumer_core.get("policyHash") or ""
provider_id = consumer_core.get("providerId") or "provider"
consumer_id = consumer_core.get("consumerId") or "consumer"
ts_millis = int(consumer_core.get("timestamp") or 0)

record = {
  "agreementId": agreement_id,
  "assetId": asset_id,
  "provider": provider_id,
  "consumer": consumer_id,
  "policyHash": policy_hash,
  "providerSummaryHash": provider_hash,
  "consumerSummaryHash": consumer_hash,
  "status": status,
  "tsMillis": ts_millis,
}
record_canon = json.dumps(record, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
record_hash = hashlib.sha256(record_canon.encode("utf-8")).hexdigest()

print(json.dumps({
  "agreementId": agreement_id,
  "assetId": asset_id,
  "policyHash": policy_hash,
  "providerId": provider_id,
  "consumerId": consumer_id,
  "tsMillis": ts_millis,
  "providerSummaryHash": provider_hash,
  "consumerSummaryHash": consumer_hash,
  "status": status,
  "recordHash": record_hash
}, ensure_ascii=False))
PY
)"

agreement_id="$(python3 -c "import json,sys; print(json.load(sys.stdin)['agreementId'])" <<<"$python_out")"
asset_id="$(python3 -c "import json,sys; print(json.load(sys.stdin)['assetId'])" <<<"$python_out")"
policy_hash="$(python3 -c "import json,sys; print(json.load(sys.stdin)['policyHash'])" <<<"$python_out")"
provider_id="$(python3 -c "import json,sys; print(json.load(sys.stdin)['providerId'])" <<<"$python_out")"
consumer_id="$(python3 -c "import json,sys; print(json.load(sys.stdin)['consumerId'])" <<<"$python_out")"
ts_millis="$(python3 -c "import json,sys; print(int(json.load(sys.stdin)['tsMillis']))" <<<"$python_out")"
provider_summary_hash="$(python3 -c "import json,sys; print(json.load(sys.stdin)['providerSummaryHash'])" <<<"$python_out")"
consumer_summary_hash="$(python3 -c "import json,sys; print(json.load(sys.stdin)['consumerSummaryHash'])" <<<"$python_out")"
status="$(python3 -c "import json,sys; print(json.load(sys.stdin)['status'])" <<<"$python_out")"
record_hash="$(python3 -c "import json,sys; print(json.load(sys.stdin)['recordHash'])" <<<"$python_out")"

summary_id_consumer="consumer-${agreement_id}"
summary_id_provider="provider-${agreement_id}"
record_id="record-${agreement_id}"

psql -v ON_ERROR_STOP=1 <<SQL
BEGIN;

INSERT INTO platform.transaction_summary (summary_id, role, agreement_id, asset_id, ts_millis, policy_hash, summary_hash, meta)
VALUES ('$summary_id_consumer', 'consumer', '$agreement_id', '$asset_id', $ts_millis, '$policy_hash', '$consumer_summary_hash', '{}'::jsonb)
ON CONFLICT (summary_id) DO UPDATE
SET asset_id = EXCLUDED.asset_id,
    ts_millis = EXCLUDED.ts_millis,
    policy_hash = EXCLUDED.policy_hash,
    summary_hash = EXCLUDED.summary_hash;

INSERT INTO platform.transaction_summary (summary_id, role, agreement_id, asset_id, ts_millis, policy_hash, summary_hash, meta)
VALUES ('$summary_id_provider', 'provider', '$agreement_id', '$asset_id', $ts_millis, '$policy_hash', '$provider_summary_hash', '{}'::jsonb)
ON CONFLICT (summary_id) DO UPDATE
SET asset_id = EXCLUDED.asset_id,
    ts_millis = EXCLUDED.ts_millis,
    policy_hash = EXCLUDED.policy_hash,
    summary_hash = EXCLUDED.summary_hash;

INSERT INTO platform.transaction_record (
  record_id, agreement_id, asset_id, provider_participant, consumer_participant,
  policy_hash, provider_summary_hash, consumer_summary_hash, status
)
VALUES (
  '$record_id', '$agreement_id', '$asset_id', '$provider_id', '$consumer_id',
  '$policy_hash', '$provider_summary_hash', '$consumer_summary_hash', '$status'
)
ON CONFLICT (record_id) DO UPDATE
SET policy_hash = EXCLUDED.policy_hash,
    provider_summary_hash = EXCLUDED.provider_summary_hash,
    consumer_summary_hash = EXCLUDED.consumer_summary_hash,
    status = EXCLUDED.status,
    verified_at = now();

COMMIT;
SQL

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
"$ROOT/scripts/audit/platform-anchor.sh" "transaction" "$record_id" "$record_hash"

echo "transaction_record: $record_id status=$status agreement=$agreement_id asset=$asset_id policy_hash=$policy_hash"



#!/usr/bin/env bash
set -euo pipefail

# Three-party consensus transaction recording (provider + consumer summaries, platform verifies).
#
# Inputs:
# - Agreement ID (agr_id in edc_contract_agreement)
#
# What it does:
# - Reads a minimal summary from consumer schema + provider schema:
#   - agreementId, assetId, timestamp, policyHash, participant IDs
# - Computes summary hashes
# - Records both summaries + a platform transaction_record row (VERIFIED/MISMATCH)
# - Anchors the transaction_record hash into the platform audit hash chain
#
# NOTE:
# - Stores only summary hashes + minimal identifiers (no raw data).

agreement_id_input="${1:-}"
if [[ -z "$agreement_id_input" ]]; then
  echo "Usage: $0 <agreement_id_or_agr_id>" >&2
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
command -v shasum >/dev/null 2>&1 || { echo "shasum not found" >&2; exit 2; }

canonical_sha256() {
  # Reads JSON from stdin, canonicalizes (sorted keys, no whitespace), prints SHA-256 hex.
  python3 - <<'PY'
import json, sys, hashlib
data = json.load(sys.stdin)
canon = json.dumps(data, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
print(hashlib.sha256(canon.encode("utf-8")).hexdigest())
PY
}

read_agreement_json() {
  local schema="$1"
  local id_or_ext="$2"
  # Returns one JSON object:
  # {agreementId, assetId, providerId, consumerId, tsMillis, policy}
  psql -tA -v ON_ERROR_STOP=1 -c "
    SELECT json_build_object(
      'agreementId', agr_agreement_id,
      'assetId', asset_id,
      'providerId', provider_agent_id,
      'consumerId', consumer_agent_id,
      'tsMillis', COALESCE(signing_date, 0),
      'policy', policy
    )::text
    FROM \"$schema\".edc_contract_agreement
    WHERE agr_id = '$id_or_ext' OR agr_agreement_id = '$id_or_ext'
    LIMIT 1;
  "
}

consumer_json="$(read_agreement_json consumer "$agreement_id_input" | tr -d $'\n')"
provider_json="$(read_agreement_json provider "$agreement_id_input" | tr -d $'\n')"

if [[ -z "$consumer_json" ]]; then
  echo "No agreement found in consumer schema: $agreement_id_input" >&2
  exit 3
fi
if [[ -z "$provider_json" ]]; then
  echo "No agreement found in provider schema: $agreement_id_input" >&2
  exit 3
fi

# Extract fields and compute policy hash + summary hash
consumer_policy_hash="$(printf '%s' "$consumer_json" | python3 -c "import json,sys; d=json.load(sys.stdin); import hashlib; canon=json.dumps(d.get('policy'), sort_keys=True, separators=(',',':'), ensure_ascii=False); print(hashlib.sha256(canon.encode()).hexdigest())")"
provider_policy_hash="$(printf '%s' "$provider_json" | python3 -c "import json,sys; d=json.load(sys.stdin); import hashlib; canon=json.dumps(d.get('policy'), sort_keys=True, separators=(',',':'), ensure_ascii=False); print(hashlib.sha256(canon.encode()).hexdigest())")"

consumer_summary="$(printf '%s' "$consumer_json" | python3 -c "import json,sys; d=json.load(sys.stdin); out={'agreementId':d['agreementId'],'assetId':d['assetId'],'timestamp':d['tsMillis'],'policyHash':sys.argv[1],'providerId':d['providerId'],'consumerId':d['consumerId']}; import json as j; print(j.dumps(out))" "$consumer_policy_hash")"
provider_summary="$(printf '%s' "$provider_json" | python3 -c "import json,sys; d=json.load(sys.stdin); out={'agreementId':d['agreementId'],'assetId':d['assetId'],'timestamp':d['tsMillis'],'policyHash':sys.argv[1],'providerId':d['providerId'],'consumerId':d['consumerId']}; import json as j; print(j.dumps(out))" "$provider_policy_hash")"

consumer_summary_hash="$(printf '%s' "$consumer_summary" | canonical_sha256)"
provider_summary_hash="$(printf '%s' "$provider_summary" | canonical_sha256)"

# Determine consensus
status="MISMATCH"
policy_hash="$consumer_policy_hash"
if [[ "$consumer_summary_hash" == "$provider_summary_hash" ]]; then
  status="VERIFIED"
fi

# Extract stable fields for record row from consumer summary (authoritative for ids)
agreement_id="$(printf '%s' "$consumer_summary" | python3 -c "import json,sys; print(json.load(sys.stdin)['agreementId'])")"
asset_id="$(printf '%s' "$consumer_summary" | python3 -c "import json,sys; print(json.load(sys.stdin)['assetId'])")"
provider_id="$(printf '%s' "$consumer_summary" | python3 -c "import json,sys; print(json.load(sys.stdin)['providerId'] or 'provider')")"
consumer_id="$(printf '%s' "$consumer_summary" | python3 -c "import json,sys; print(json.load(sys.stdin)['consumerId'] or 'consumer')")"
ts_millis="$(printf '%s' "$consumer_summary" | python3 -c "import json,sys; print(int(json.load(sys.stdin)['timestamp']))")"

summary_id_consumer="consumer-${agreement_id}"
summary_id_provider="provider-${agreement_id}"
record_id="record-${agreement_id}"

# Store summaries + record (idempotent-ish via upsert)
psql -v ON_ERROR_STOP=1 <<SQL
BEGIN;

INSERT INTO platform.transaction_summary (summary_id, role, agreement_id, asset_id, ts_millis, policy_hash, summary_hash, meta)
VALUES ('$summary_id_consumer', 'consumer', '$agreement_id', '$asset_id', $ts_millis, '$consumer_policy_hash', '$consumer_summary_hash', '{}'::jsonb)
ON CONFLICT (summary_id) DO UPDATE
SET asset_id = EXCLUDED.asset_id,
    ts_millis = EXCLUDED.ts_millis,
    policy_hash = EXCLUDED.policy_hash,
    summary_hash = EXCLUDED.summary_hash;

INSERT INTO platform.transaction_summary (summary_id, role, agreement_id, asset_id, ts_millis, policy_hash, summary_hash, meta)
VALUES ('$summary_id_provider', 'provider', '$agreement_id', '$asset_id', $ts_millis, '$provider_policy_hash', '$provider_summary_hash', '{}'::jsonb)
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

# Anchor record hash (hash canonical record JSON)
record_json="$(python3 - <<PY
import json
print(json.dumps({
  "agreementId": "$agreement_id",
  "assetId": "$asset_id",
  "provider": "$provider_id",
  "consumer": "$consumer_id",
  "policyHash": "$policy_hash",
  "providerSummaryHash": "$provider_summary_hash",
  "consumerSummaryHash": "$consumer_summary_hash",
  "status": "$status",
  "tsMillis": $ts_millis
}))
PY
)"
record_hash="$(printf '%s' "$record_json" | canonical_sha256)"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
"$ROOT/scripts/audit/platform-anchor.sh" "transaction" "$record_id" "$record_hash"

echo "transaction_record: $record_id status=$status agreement=$agreement_id asset=$asset_id policy_hash=$policy_hash"



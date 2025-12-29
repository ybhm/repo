#!/usr/bin/env bash
set -euo pipefail

# Connector-side transaction summary generation (demo-grade).
#
# This script simulates "provider/consumer connector generates summary after completion".
# In a production design, this would be emitted by the connector runtime itself and sent to the platform.
#
# Inputs:
#   connector_role: provider|consumer
#   agreement_id: agreement external id (agr_agreement_id) or internal (agr_id)
#
# Output (stdout): JSON summary with fields:
# - agreementId, assetId, timestamp, policyHash, providerId, consumerId, role, summaryHash
#
# Requires:
# - Postgres access to demoDB_EDC and the corresponding schema.

role="${1:-}"
agreement_id_input="${2:-}"

if [[ -z "$role" || -z "$agreement_id_input" ]]; then
  echo "Usage: $0 <provider|consumer> <agreement_id_or_agr_id>" >&2
  exit 2
fi
if [[ "$role" != "provider" && "$role" != "consumer" ]]; then
  echo "Invalid role: $role (expected provider|consumer)" >&2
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

schema="$role"

agreement_json="$(psql -tA -v ON_ERROR_STOP=1 -c "
  SELECT json_build_object(
    'agreementId', agr_agreement_id,
    'assetId', asset_id,
    'providerId', provider_agent_id,
    'consumerId', consumer_agent_id,
    'tsMillis', COALESCE(signing_date, 0),
    'policy', policy
  )::text
  FROM \"$schema\".edc_contract_agreement
  WHERE agr_id = '$agreement_id_input' OR agr_agreement_id = '$agreement_id_input'
  LIMIT 1;
" | tr -d $'\n')"

if [[ -z "$agreement_json" ]]; then
  echo "No agreement found in schema=$schema for id=$agreement_id_input" >&2
  exit 3
fi

python3 -c "
import json, sys, hashlib
role = sys.argv[1]
doc = json.load(sys.stdin)

policy = doc.get('policy')
policy_canon = json.dumps(policy, sort_keys=True, separators=(',', ':'), ensure_ascii=False)
policy_hash = hashlib.sha256(policy_canon.encode('utf-8')).hexdigest()

summary = {
  'role': role,
  'agreementId': doc.get('agreementId'),
  'assetId': doc.get('assetId'),
  'timestamp': int(doc.get('tsMillis') or 0),
  'policyHash': policy_hash,
  'providerId': doc.get('providerId'),
  'consumerId': doc.get('consumerId'),
}
summary_canon = json.dumps(summary, sort_keys=True, separators=(',', ':'), ensure_ascii=False)
summary_hash = hashlib.sha256(summary_canon.encode('utf-8')).hexdigest()
summary['summaryHash'] = summary_hash
print(json.dumps(summary, ensure_ascii=False))
" "$role" <<<"$agreement_json"



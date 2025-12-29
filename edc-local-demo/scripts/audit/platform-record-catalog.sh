#!/usr/bin/env bash
set -euo pipefail

# Catalog anchoring (logical centralization + verifiable source, demo-grade).
#
# This script:
# - Queries the Federated Catalog query endpoint
# - Computes a SHA-256 hash of the returned JSON payload (canonicalized)
# - Records ONLY the hash + minimal provenance metadata in platform.catalog_anchor
# - Anchors the hash into the platform audit hash chain
#
# NOTE:
# - The platform does not generate catalog entries; it only aggregates and anchors what it observes.
# - For a thesis-grade version, connectors would additionally sign catalog metadata; this demo anchors hashes.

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

command -v curl >/dev/null 2>&1 || { echo "curl not found" >&2; exit 2; }
command -v psql >/dev/null 2>&1 || { echo "psql not found" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 2; }

FC_URL="${FC_URL:-http://localhost:8181/api/catalog/v1alpha/catalog/query}"

# Minimal JSON-LD QuerySpec to satisfy FC JSON-LD interceptor.
QUERY_BODY='{"@context":{"@vocab":"https://w3id.org/edc/v0.0.1/ns/"},"@type":"QuerySpec"}'

tmp_body="$(mktemp)"
trap 'rm -f "$tmp_body"' EXIT

http_code="$(curl -sS -o "$tmp_body" -w '%{http_code}' -X POST "$FC_URL" -H 'Content-Type: application/json' --data-binary "$QUERY_BODY" || true)"
payload="$(cat "$tmp_body" || true)"

if [[ "$http_code" != "200" ]]; then
  echo "Federated Catalog query failed: http=$http_code url=$FC_URL body=$(printf '%s' "$payload" | head -c 200)" >&2
  exit 3
fi

hash="$(python3 -c "import json,sys,hashlib; data=json.load(sys.stdin); canon=json.dumps(data, sort_keys=True, separators=(',',':'), ensure_ascii=False); print(hashlib.sha256(canon.encode('utf-8')).hexdigest())" <<<"$payload")"

anchor_id="catalog-$(date +%s)"
directory_rows="$(psql -tA -v ON_ERROR_STOP=1 -F $'\t' -c "select participant_id, connector_did, dsp_url from platform.participant_directory order by participant_id;" || true)"

meta="$(FC_URL="$FC_URL" DIRECTORY_ROWS="$directory_rows" python3 -c "
import json, os, sys
data = json.load(sys.stdin)
raw_rows = os.environ.get('DIRECTORY_ROWS','')
directory = []
for line in [l for l in raw_rows.splitlines() if l.strip()]:
  parts = line.split('\\t')
  if len(parts) >= 3:
    directory.append({'participantId': parts[0], 'connectorDid': parts[1], 'dspUrl': parts[2]})
meta = {
  'source': 'federated-catalog',
  'fcUrl': os.environ.get('FC_URL',''),
  'topLevelKeys': sorted(list(data.keys())) if isinstance(data, dict) else [],
  'participantDirectorySnapshot': directory
}
print(json.dumps(meta, ensure_ascii=False))
" <<<"$payload")"

psql -v ON_ERROR_STOP=1 -c \
  "INSERT INTO platform.catalog_anchor (anchor_id, source, catalog_hash, meta) VALUES ('$anchor_id','federated-catalog','$hash','${meta}'::jsonb);"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
"$ROOT/scripts/audit/platform-anchor.sh" "catalog" "$anchor_id" "$hash"

echo "catalog_anchor: id=$anchor_id hash=$hash"



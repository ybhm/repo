#!/usr/bin/env bash
set -euo pipefail

PROVIDER_MGMT_URL="http://localhost:9191/api/management"
API_KEY="${EDC_API_KEY:-password}"

ASSET_ID="demo-asset"
POLICY_ID="demo-policy"
CONTRACT_DEF_ID="demo-contractdef"

hdr=(-H "x-api-key: ${API_KEY}" -H 'Content-Type: application/json')

create_asset() {
  curl -sS -o /tmp/edc-asset-create.json -w '%{http_code}' \
    -X POST "${PROVIDER_MGMT_URL}/v3/assets" \
    "${hdr[@]}" \
    -d @- <<JSON
{
  "@context": { "@vocab": "https://w3id.org/edc/v0.0.1/ns/" },
  "@id": "${ASSET_ID}",
  "properties": {
    "name": "Demo Asset",
    "description": "Minimal asset for Federated Catalog demo"
  },
  "dataAddress": {
    "type": "HttpData",
    "baseUrl": "https://example.com/data"
  }
}
JSON
}

create_policy() {
  curl -sS -o /tmp/edc-policy-create.json -w '%{http_code}' \
    -X POST "${PROVIDER_MGMT_URL}/v3/policydefinitions" \
    "${hdr[@]}" \
    -d @- <<JSON
{
  "@context": { "@vocab": "https://w3id.org/edc/v0.0.1/ns/" },
  "@id": "${POLICY_ID}",
  "policy": {
    "@context": "http://www.w3.org/ns/odrl.jsonld",
    "@type": "Set",
    "permission": [],
    "prohibition": [],
    "obligation": []
  }
}
JSON
}

create_contract_definition() {
  curl -sS -o /tmp/edc-contractdef-create.json -w '%{http_code}' \
    -X POST "${PROVIDER_MGMT_URL}/v3/contractdefinitions" \
    "${hdr[@]}" \
    -d @- <<JSON
{
  "@context": { "@vocab": "https://w3id.org/edc/v0.0.1/ns/" },
  "@id": "${CONTRACT_DEF_ID}",
  "accessPolicyId": "${POLICY_ID}",
  "contractPolicyId": "${POLICY_ID}",
  "assetsSelector": [
    {
      "operandLeft": "https://w3id.org/edc/v0.0.1/ns/id",
      "operator": "=",
      "operandRight": "${ASSET_ID}"
    }
  ]
}
JSON
}

post_or_ignore_409() {
  local name="$1"
  local http_code="$2"
  local body_file="$3"

  if [[ "$http_code" == "200" || "$http_code" == "201" || "$http_code" == "204" ]]; then
    echo "$name: created (http $http_code)"
    return 0
  fi

  if [[ "$http_code" == "409" ]]; then
    echo "$name: already exists (http 409)"
    return 0
  fi

  echo "$name: failed (http $http_code)" >&2
  cat "$body_file" >&2 || true
  exit 1
}

echo "Creating provider demo resources on ${PROVIDER_MGMT_URL} (x-api-key=${API_KEY})"

code="$(create_asset)"; post_or_ignore_409 "asset" "$code" /tmp/edc-asset-create.json
code="$(create_policy)"; post_or_ignore_409 "policydefinition" "$code" /tmp/edc-policy-create.json
code="$(create_contract_definition)"; post_or_ignore_409 "contractdefinition" "$code" /tmp/edc-contractdef-create.json

echo "Done. Provider should now advertise offers for asset '${ASSET_ID}'."

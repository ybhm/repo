#!/usr/bin/env bash
set -euo pipefail

API_KEY="${EDC_API_KEY:-password}"

FC_QUERY_URL="http://localhost:8181/api/catalog/v1alpha/catalog/query"
PROVIDER_DSP_WELLKNOWN="http://localhost:9193/protocol/.well-known/dspace-version"

# Minimal JSON-LD QuerySpec to satisfy the FC JSON-LD interceptor
FC_QUERY_BODY='{"@context":{"@vocab":"https://w3id.org/edc/v0.0.1/ns/"},"@type":"QuerySpec"}'

check_http_200_get() {
  local name="$1"
  local url="$2"

  local code
  code=$(curl -sS -o "/tmp/verify-${name}.json" -w '%{http_code}' "$url")
  if [[ "$code" != "200" ]]; then
    echo "$name: expected 200, got $code" >&2
    cat "/tmp/verify-${name}.json" >&2 || true
    exit 1
  fi
  echo "$name: OK"
}

check_http_200_post_fc() {
  local name="$1"
  local url="$2"

  local code
  code=$(curl -sS -o "/tmp/verify-${name}.json" -w '%{http_code}' \
    -X POST "$url" \
    -H 'Content-Type: application/json' \
    --data-binary "$FC_QUERY_BODY")

  if [[ "$code" != "200" ]]; then
    echo "$name: expected 200, got $code" >&2
    cat "/tmp/verify-${name}.json" >&2 || true
    exit 1
  fi
  echo "$name: OK"
}

poll_fc_for_demo_asset() {
  local timeout_s="${1:-60}"
  local started
  started=$(date +%s)

  while true; do
    local now
    now=$(date +%s)
    if (( now - started > timeout_s )); then
      echo "FC did not return demo asset within ${timeout_s}s" >&2
      echo "Last response: /tmp/verify-fc-catalog.json" >&2
      exit 1
    fi

    local code
    code=$(curl -sS -o /tmp/verify-fc-catalog.json -w '%{http_code}' \
      -X POST "${FC_QUERY_URL}?flatten=true" \
      -H 'Content-Type: application/json' \
      --data-binary "$FC_QUERY_BODY")

    if [[ "$code" != "200" ]]; then
      echo "FC query failed (http $code)" >&2
      cat /tmp/verify-fc-catalog.json >&2 || true
      exit 1
    fi

    if grep -q 'demo-asset' /tmp/verify-fc-catalog.json; then
      echo "FC: demo-asset found in cached catalog"
      return 0
    fi

    sleep 2
  done
}

echo "Verifying endpoints..."
check_http_200_get "provider_dsp_wellknown" "$PROVIDER_DSP_WELLKNOWN"
check_http_200_post_fc "fc_query" "$FC_QUERY_URL"

echo

echo "Bootstrapping provider resources (asset/policy/contract)..."
EDC_API_KEY="$API_KEY" "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bootstrap-provider.sh"

echo

echo "Polling Federated Catalog for demo-asset..."
poll_fc_for_demo_asset 60

echo

echo "Success: FederatedCatalog returns provider content including demo-asset."

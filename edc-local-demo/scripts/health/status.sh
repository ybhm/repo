#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/env/env.sh"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing command: $1" >&2; exit 1; }
}

require_cmd lsof
require_cmd curl

is_running() {
  local pidfile="$1"
  if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
    echo "running (pid=$(cat "$pidfile"))"
  else
    echo "not running"
  fi
}

is_listening() {
  local port="$1"
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "listening"
  else
    echo "not-listening"
  fi
}

check_http() {
  local name="$1"
  local method="$2"
  local url="$3"
  local body="${4:-}"

  local code
  if [[ "$method" == "GET" ]]; then
    code="$(curl -sS -o /dev/null -w '%{http_code}' "$url" || true)"
  else
    code="$(curl -sS -o /dev/null -w '%{http_code}' -X "$method" -H 'Content-Type: application/json' --data-binary "$body" "$url" || true)"
  fi

  if [[ "$code" == "200" || "$code" == "204" ]]; then
    echo "$name: OK (http $code)"
  else
    echo "$name: FAIL (http $code) url=$url"
  fi
}

echo "provider:          $(is_running "$PID_PROVIDER")"
echo "federated-catalog: $(is_running "$PID_FC")"
echo "consumer:          $(is_running "$PID_CONSUMER")"

echo
echo "ports:"
echo "- 8181 (fc catalog):           $(is_listening 8181)"
echo "- 9191 (provider mgmt):        $(is_listening 9191)"
echo "- 9192 (provider control):     $(is_listening 9192)"
echo "- 9193 (provider protocol):    $(is_listening 9193)"
echo "- 9291 (consumer mgmt):        $(is_listening 9291)"
echo "- 9292 (consumer control):     $(is_listening 9292)"
echo "- 9293 (consumer protocol):    $(is_listening 9293)"

echo
echo "http checks:"
check_http "provider dsp well-known" "GET" "http://localhost:9193/protocol/.well-known/dspace-version"
check_http "consumer dsp well-known" "GET" "http://localhost:9293/protocol/.well-known/dspace-version"

# Minimal JSON-LD QuerySpec to satisfy the FC JSON-LD interceptor.
FC_QUERY_BODY='{"@context":{"@vocab":"https://w3id.org/edc/v0.0.1/ns/"},"@type":"QuerySpec"}'
check_http "federated catalog query" "POST" "http://localhost:8181/api/catalog/v1alpha/catalog/query" "$FC_QUERY_BODY"

echo
echo "logs:"
echo "- provider:          $LOG_PROVIDER"
echo "- federated-catalog: $LOG_FC"
echo "- consumer:          $LOG_CONSUMER"



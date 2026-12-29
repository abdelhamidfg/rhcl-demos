#!/usr/bin/env bash
# Calls the external API through the gateway: no key, a wrong key, then $KEY if set.
# Usage: KEY=<api key> ./test-calls.sh <gateway-address> [hostname]
set -euo pipefail
GW=${1:?gateway address, for example the one in the Gateway status}
HOST=${2:-api.external.example.com}
URL="http://$GW/demo?x=1"

status() { curl -s -o /dev/null -w "$1: %{http_code}\n" -H "Host: $HOST" "${@:2}" "$URL"; }
status "no key"
status "wrong key" -H "Authorization: APIKEY wrong"
[ -n "${KEY:-}" ] || exit 0
status "valid key" -H "Authorization: APIKEY $KEY"

# The full answer holds the caller's public IP address, so show only these fields.
curl -s -H "Host: $HOST" -H "Authorization: APIKEY $KEY" "$URL" |
  jq '{method, path, args, host: .headers.HTTP_HOST, key_received: (.headers | has("HTTP_AUTHORIZATION"))}'

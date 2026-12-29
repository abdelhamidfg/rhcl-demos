#!/usr/bin/env bash
# Sends demo calls as alice and bob, plus some without a key (expect 401).
# Usage: ./demo-traffic.sh <gateway-address> [hostname] [rounds]
set -euo pipefail
GW=${1:?gateway address, for example the one in the Gateway status}
HOST=${2:-api.toystore.example.com}
ROUNDS=${3:-60}
call() { curl -s -o /dev/null -w "$1 %{http_code}\n" -X "$2" -H "Host: $HOST" "${@:3}" "http://$GW/toys"; }
for _ in $(seq "$ROUNDS"); do
  call alice GET -H 'Authorization: APIKEY IAMALICE'
  call alice GET -H 'Authorization: APIKEY IAMALICE'
  call alice POST -H 'Authorization: APIKEY IAMALICE'
  call bob GET -H 'Authorization: APIKEY IAMBOB'
  call no-key GET
  sleep 1
done

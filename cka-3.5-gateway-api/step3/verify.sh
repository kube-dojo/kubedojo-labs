#!/bin/bash
# Step 3: team-a is admitted to the web-gw listener, route shop is accepted with
# resolved references, and live requests through the Gateway reach the backend
# each match selects. Exit 0 when met, 1 when not. A failed kubectl or curl
# call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
status=$(kubectl get httproute shop -n team-a -o jsonpath='{.status.parents[0].parentRef.namespace}/{.status.parents[0].parentRef.name} {.status.parents[0].conditions[?(@.type=="Accepted")].status} {.status.parents[0].conditions[?(@.type=="ResolvedRefs")].status}' 2>/dev/null) ||
  fail "HTTPRoute shop not found in team-a"
[ "$status" = "infra/web-gw True True" ] ||
  fail "route shop is not accepted with resolved references by infra/web-gw (parent, Accepted, ResolvedRefs: '$status')"
expect() {  # expect <body> <path> [curl arguments]
  local want="$1 [200]" path=$2 got
  shift 2
  got=$(kd-curl shop.example.com "$path" "$@" 2>&1) || fail "request to shop.example.com$path $* failed: $got"
  [ "$got" = "$want" ] || fail "shop.example.com$path $* returned '$got', expected '$want'"
}
expect api-v1 /api/orders
expect api-v2 /api/orders -H 'X-Version: v2'
expect web /
expect web /apiary
label=$(kubectl get namespace team-a -o jsonpath='{.metadata.labels.gateway-access}' 2>/dev/null) ||
  fail "namespace team-a not found"
[ "$label" = true ] || fail "namespace team-a is not labelled gateway-access=true, as the listener selector requires"
echo "PASS: route shop is attached and its path and header matches reach api-v1, api-v2 and web."
exit 0

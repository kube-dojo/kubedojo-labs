#!/bin/bash
# Step 4: Service external-web has no selector and one port named http on 80,
# and the EndpointSlice external-web-1, managed by staff and labelled for
# external-web, lists exactly one ready IPv4 endpoint: a current web Pod IP.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
spec=$(kubectl -n endpoints-lab get service external-web -o jsonpath='{.spec.selector}|{.spec.ports[*].name}|{.spec.ports[*].port}' 2>/dev/null) ||
  fail "Service external-web not found in endpoints-lab"
[ "$spec" = '|http|80' ] || fail "external-web is '$spec'; want no selector and one port named http on 80"
slice=$(kubectl -n endpoints-lab get endpointslice external-web-1 -o jsonpath='{.metadata.labels.kubernetes\.io/service-name}|{.metadata.labels.endpointslice\.kubernetes\.io/managed-by}|{.addressType}|{.ports[*].name}|{.ports[*].port}|{.ports[*].protocol}' 2>/dev/null) ||
  fail "EndpointSlice external-web-1 not found in endpoints-lab"
[ "$slice" = 'external-web|staff|IPv4|http|80|TCP' ] ||
  fail "external-web-1 is '$slice'; want service-name external-web, managed-by staff, IPv4, port http 80/TCP"
endpoints=$(kubectl -n endpoints-lab get endpointslice external-web-1 -o jsonpath='{range .endpoints[*]}{.addresses[*]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot read the endpoints of external-web-1"
pods=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the web Pods"
[ "$(grep -c . <<<"$endpoints")" = 1 ] || fail "external-web-1 must list exactly one endpoint"
read -r address ready <<<"$endpoints"
[ "$ready" = true ] || fail "the endpoint $address must be marked ready: true"
grep -qxF -- "$address" <<<"$pods" || fail "the endpoint $address is not the IP of a web Pod"
echo "PASS: external-web is selectorless and backed by your EndpointSlice external-web-1."
exit 0

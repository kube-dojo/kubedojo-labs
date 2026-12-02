#!/bin/bash
# Step 8: deny-trace-backend is gone and the data path works again, proven by
# traffic: the Service and every ready backend endpoint return HTTP 200 from the
# client. Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a
# value; curl's status is checked with its exit code.
fail() { echo "FAIL: $*"; exit 1; }
# probe <url>: prints "<curl exit> <HTTP status>" from the client Pod, 5 s limit.
probe() {
  local out rc
  out=$(kubectl -n trace-lab exec client -- curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "$1" 2>/dev/null)
  rc=$?
  echo "$rc $out"
}
left=$(kubectl -n trace-lab get networkpolicy deny-trace-backend --ignore-not-found -o name 2>/dev/null) ||
  fail "cannot read NetworkPolicies in trace-lab"
[ -z "$left" ] || fail "NetworkPolicy deny-trace-backend still exists; delete it"
slices=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of trace-svc"
ready=$(awk '$2 == "true" {print $1}' <<<"$slices")
[ -n "$ready" ] || fail "trace-svc has no ready endpoints"
[ "$(probe http://trace-svc)" = "0 200" ] ||
  fail "trace-svc does not answer HTTP 200 from client: the path is not restored (is another policy still selecting the backend?)"
for ip in $ready; do
  [ "$(probe "http://$ip")" = "0 200" ] || fail "backend endpoint $ip does not answer HTTP 200 directly"
done
echo "PASS: deny-trace-backend is gone and trace-svc and every endpoint answer HTTP 200."
exit 0

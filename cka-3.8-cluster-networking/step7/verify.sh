#!/bin/bash
# Step 7: the backend Pods are cut off by deny-trace-backend, proven by traffic.
# DNS and the unselected control Pod still answer (the allowed controls), while
# the Service and every ready backend endpoint time out; then the policy object
# is the one the step asks for. Exit 0 when met, 1 when not. A failed kubectl
# call is unmet, never a value; curl's status is checked with its exit code.
fail() { echo "FAIL: $*"; exit 1; }
# probe <url>: prints "<curl exit> <HTTP status>" from the client Pod, 5 s limit.
# A failure of kubectl itself exits 1 and so matches neither "0 200" nor "28 000".
probe() {
  local out rc
  out=$(kubectl -n trace-lab exec client -- curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "$1" 2>/dev/null)
  rc=$?
  echo "$rc $out"
}
svc_ip=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "Service trace-svc not found in trace-lab"
[ -n "$svc_ip" ] || fail "Service trace-svc has no ClusterIP"
answer=$(kubectl -n trace-lab exec client -- dig +short +time=2 +tries=1 trace-svc.trace-lab.svc.cluster.local. 2>/dev/null) ||
  fail "DNS lookup of trace-svc from client failed"
[ "$answer" = "$svc_ip" ] || fail "DNS answered '$answer' for trace-svc, expected $svc_ip"
control_ip=$(kubectl -n trace-lab get pod control -o jsonpath='{.status.podIP}' 2>/dev/null) ||
  fail "Pod control not found in trace-lab"
[ -n "$control_ip" ] || fail "Pod control has no IP"
[ "$(probe "http://$control_ip")" = "0 200" ] ||
  fail "the control Pod does not answer: the client or the network is broken, not only the backend"
slices=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of trace-svc"
ready=$(awk '$2 == "true" {print $1}' <<<"$slices")
[ -n "$ready" ] || fail "trace-svc has no ready endpoints: the backend must stay ready, only unreachable"
[ "$(probe http://trace-svc)" = "28 000" ] ||
  fail "trace-svc still answers (or fails another way): the backend is not cut off; if deny-trace-backend exists, this cluster's network plugin does not enforce it or it does not select the backend Pods"
for ip in $ready; do
  [ "$(probe "http://$ip")" = "28 000" ] || fail "backend endpoint $ip still answers directly"
done
policy=$(kubectl -n trace-lab get networkpolicy deny-trace-backend \
  -o jsonpath='{.spec.podSelector.matchLabels.app}|{.spec.podSelector.matchExpressions}|{.spec.policyTypes[*]}|{.spec.ingress}' 2>/dev/null) ||
  fail "NetworkPolicy deny-trace-backend not found in trace-lab"
[ "$policy" = "trace-backend||Ingress|" ] ||
  fail "deny-trace-backend must select app=trace-backend, list policyTypes Ingress only and allow no ingress; got '$policy'"
echo "PASS: DNS and the control answer; trace-svc and its endpoints time out under deny-trace-backend."
exit 0

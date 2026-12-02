#!/bin/bash
# Step 2: deny-all-ingress isolates every Pod in netpol-lab for ingress. Proven
# with traffic, tier by tier: a connection into each Pod fails while that Pod
# still serves its own page over loopback (the positive control), so neither a
# stopped server nor a cluster that ignores NetworkPolicy can pass.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
blocked() {  # blocked <client pod> <server pod>
  local ip
  ip=$(kubectl -n netpol-lab get pod "$2" -o jsonpath='{.status.podIP}' 2>/dev/null) && [ -n "$ip" ] ||
    fail "cannot read the IP of Pod $2 in netpol-lab"
  kd-expect succeeds "$2" wget -q -O /dev/null -T 2 http://127.0.0.1/ >/dev/null 2>&1 ||
    fail "control failed: $2 does not serve its own page over loopback, so a blocked request would prove nothing"
  kd-expect fails "$1" wget -q -O /dev/null -T 2 "http://$ip/" >/dev/null 2>&1 ||
    fail "$1 still reaches $2 ($ip) while $2 is serving: either no policy isolates $2 for ingress, or this cluster's network plugin does not enforce NetworkPolicy"
}
kubectl -n netpol-lab get networkpolicy deny-all-ingress -o name >/dev/null 2>&1 ||
  fail "NetworkPolicy deny-all-ingress not found in netpol-lab"
blocked frontend backend
blocked backend database
blocked database frontend
echo "PASS: deny-all-ingress blocks ingress to every tier while each server still answers on loopback."
exit 0

#!/bin/bash
# Step 3: the Pods web-1, web-2 and client are Ready, and the client reaches
# each web Pod by its Pod IP: a traffic test whose wget exit status, bounded
# by a timeout, decides the result.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
for name in web-1 web-2 client; do
  ready=$(kubectl -n cni-lab get pod "$name" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null) ||
    fail "Pod $name not found in cni-lab"
  [ "$ready" = True ] || fail "Pod $name is not Ready"
done
for name in web-1 web-2; do
  ip=$(kubectl -n cni-lab get pod "$name" -o jsonpath='{.status.podIP}' 2>/dev/null) || fail "cannot read Pod $name"
  [ -n "$ip" ] || fail "Pod $name has no Pod IP"
  timeout 20 kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$ip/" >/dev/null 2>&1 ||
    fail "client cannot fetch http://$ip/ from $name within 10 seconds"
done
echo "PASS: client reaches web-1 and web-2 by Pod IP."
exit 0

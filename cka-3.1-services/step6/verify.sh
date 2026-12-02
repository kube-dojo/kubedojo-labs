#!/bin/bash
# Step 6: Service web is back on the default internalTrafficPolicy Cluster.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
policy=$(kubectl -n services-lab get service web -o jsonpath='{.spec.internalTrafficPolicy}' 2>/dev/null) ||
  fail "Service web not found in services-lab"
[ "$policy" = Cluster ] || fail "web has internalTrafficPolicy '$policy'; restore Cluster"
echo "PASS: web is back on internalTrafficPolicy Cluster."
exit 0

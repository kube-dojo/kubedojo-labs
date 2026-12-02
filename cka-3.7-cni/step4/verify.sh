#!/bin/bash
# Step 4: the ClusterIP Service web selects app=web on port 80, and the client
# fetches it by its full DNS name: one traffic test proves DNS, the Service
# translation and the Pod path together, its wget bounded by a timeout.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
svc=$(kubectl -n cni-lab get service web -o jsonpath='{.spec.type} {.spec.selector.app} {.spec.ports[0].port}' 2>/dev/null) ||
  fail "Service web not found in cni-lab"
[ "$svc" = "ClusterIP web 80" ] || fail "Service web is '$svc'; expected type ClusterIP, selector app=web, port 80"
timeout 20 kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://web.cni-lab.svc.cluster.local/ >/dev/null 2>&1 ||
  fail "client cannot fetch http://web.cni-lab.svc.cluster.local/ within 10 seconds: check the Service's targetPort and EndpointSlice"
echo "PASS: client reaches Service web by its full DNS name."
exit 0

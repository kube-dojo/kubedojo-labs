#!/bin/bash
# Step 3: Service web-np is a NodePort for the web Pods (selector app=web,
# port 80, targetPort http) on the fixed node port 30080.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
spec=$(kubectl -n services-lab get service web-np -o jsonpath='{.spec.type}|{.spec.selector}|{.spec.ports[*].port}|{.spec.ports[*].targetPort}|{.spec.ports[*].nodePort}' 2>/dev/null) ||
  fail "Service web-np not found in services-lab"
[ "$spec" = 'NodePort|{"app":"web"}|80|http|30080' ] ||
  fail "web-np is '$spec'; want NodePort, selector app=web, port 80, targetPort http, nodePort 30080"
echo "PASS: web-np exposes the web Pods on node port 30080."
exit 0

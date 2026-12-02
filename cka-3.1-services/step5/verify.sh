#!/bin/bash
# Step 5: Service web-alias is an ExternalName for web.services-lab.svc.cluster.local.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
spec=$(kubectl -n services-lab get service web-alias -o jsonpath='{.spec.type}|{.spec.externalName}' 2>/dev/null) ||
  fail "Service web-alias not found in services-lab"
[ "$spec" = 'ExternalName|web.services-lab.svc.cluster.local' ] ||
  fail "web-alias is '$spec'; want ExternalName for web.services-lab.svc.cluster.local"
echo "PASS: web-alias is a DNS alias for the web Service."
exit 0

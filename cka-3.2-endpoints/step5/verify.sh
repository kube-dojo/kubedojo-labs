#!/bin/bash
# Step 5: Service legacy-web has no selector and one port named http on 80; the
# Endpoints object legacy-web lists one web Pod IP on port http 80; and the
# mirroring controller has written an EndpointSlice with that same address.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
spec=$(kubectl -n endpoints-lab get service legacy-web -o jsonpath='{.spec.selector}|{.spec.ports[*].name}|{.spec.ports[*].port}' 2>/dev/null) ||
  fail "Service legacy-web not found in endpoints-lab"
[ "$spec" = '|http|80' ] || fail "legacy-web is '$spec'; want no selector and one port named http on 80"
legacy=$(kubectl -n endpoints-lab get endpoints legacy-web -o jsonpath='{.subsets[*].addresses[*].ip}|{.subsets[*].ports[*].name}|{.subsets[*].ports[*].port}' 2>/dev/null) ||
  fail "Endpoints legacy-web not found in endpoints-lab"
address=${legacy%%|*}
[ "${legacy#*|}" = 'http|80' ] || fail "Endpoints legacy-web ports are '${legacy#*|}'; want http 80"
pods=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the web Pods"
[ -n "$address" ] && [ "$address" = "${address%% *}" ] && grep -qxF -- "$address" <<<"$pods" ||
  fail "Endpoints legacy-web must list exactly one address, a web Pod IP; it lists '$address'"
mirrored=$(kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=legacy-web,endpointslice.kubernetes.io/managed-by=endpointslicemirroring-controller.k8s.io \
  -o jsonpath='{.items[*].endpoints[*].addresses[*]}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of legacy-web"
[ "$mirrored" = "$address" ] ||
  fail "no mirrored EndpointSlice lists $address (found '$mirrored'); check the skip-mirror label"
echo "PASS: the Endpoints object legacy-web is mirrored into an EndpointSlice."
exit 0

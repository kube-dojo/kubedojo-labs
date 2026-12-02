#!/bin/bash
# Step 6: Service web-headless is headless (clusterIP None), selects app=web on
# port 80, and after the drain is undone every web Pod is a ready endpoint again.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
spec=$(kubectl -n endpoints-lab get service web-headless -o jsonpath='{.spec.clusterIP}|{.spec.selector}|{.spec.ports[*].port}' 2>/dev/null) ||
  fail "Service web-headless not found in endpoints-lab"
[ "$spec" = 'None|{"app":"web"}|80' ] ||
  fail "web-headless is '$spec'; want clusterIP None, selector app=web, port 80"
pods=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP} {.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the web Pods"
replicas=$(kubectl -n endpoints-lab get deployment web -o jsonpath='{.spec.replicas}' 2>/dev/null) ||
  fail "Deployment web not found in endpoints-lab"
want=$(awk '$2 == "True" {print $1}' <<<"$pods" | sort)
[ "$(grep -c . <<<"$want")" = "$replicas" ] && [ "$(grep -c . <<<"$pods")" = "$replicas" ] ||
  fail "not every web Pod is Ready: remove /tmp/drain from the drained Pod"
slices=$(kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web-headless -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of web-headless"
got=$(awk '$2 == "true" {print $1}' <<<"$slices" | sort)
[ "$got" = "$want" ] || fail "web-headless ready endpoints [$(echo $got)] differ from the ready web Pods [$(echo $want)]"
echo "PASS: web-headless is headless and lists every web Pod as ready."
exit 0

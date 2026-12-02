#!/bin/bash
# Step 1: Service web is a ClusterIP selecting app=web on port 80 with the named
# targetPort http, and its EndpointSlices list every ready web Pod on port 80.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
endpoints_match() {  # the Service's ready endpoints equal the ready web Pod IPs
  local svc=$1 pods slices want got
  pods=$(kubectl -n services-lab get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP} {.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' 2>/dev/null) ||
    fail "cannot list the web Pods"
  slices=$(kubectl -n services-lab get endpointslices -l "kubernetes.io/service-name=$svc" -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
    fail "cannot read the EndpointSlices of $svc"
  want=$(awk '$2 == "True" {print $1}' <<<"$pods" | sort)
  got=$(awk '$2 == "true" {print $1}' <<<"$slices" | sort)
  [ -n "$want" ] && [ "$got" = "$want" ] ||
    fail "$svc ready endpoints [$(echo $got)] differ from the ready web Pods [$(echo $want)]"
}

spec=$(kubectl -n services-lab get service web -o jsonpath='{.spec.type}|{.spec.selector}|{.spec.ports[*].port}|{.spec.ports[*].targetPort}' 2>/dev/null) ||
  fail "Service web not found in services-lab"
[ "$spec" = 'ClusterIP|{"app":"web"}|80|http' ] ||
  fail "Service web is '$spec'; want type ClusterIP, selector app=web, port 80, targetPort http"
ports=$(kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{.items[*].ports[*].port}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of web"
[ "$ports" = 80 ] || fail "the EndpointSlice ports are '$ports'; want 80"
endpoints_match web
echo "PASS: Service web routes port 80 to the ready web Pods through the named port http."
exit 0

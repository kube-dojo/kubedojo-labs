#!/bin/bash
# Step 2: Service web-broken was repaired in place: its selector is exactly
# app=web and its EndpointSlices list every ready web Pod.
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

selector=$(kubectl -n services-lab get service web-broken -o jsonpath='{.spec.selector}' 2>/dev/null) ||
  fail "Service web-broken not found in services-lab"
[ "$selector" = '{"app":"web"}' ] || fail "web-broken selects '$selector'; want exactly app=web"
endpoints_match web-broken
echo "PASS: web-broken selects app=web and lists the ready web Pods."
exit 0

#!/bin/bash
# Step 2: both experiments are undone: Service web no longer publishes not-ready
# addresses, and every web Pod is Ready again and listed as a ready endpoint.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
publish=$(kubectl -n endpoints-lab get service web -o jsonpath='{.spec.publishNotReadyAddresses}' 2>/dev/null) ||
  fail "Service web not found in endpoints-lab"
[ "$publish" = true ] && fail "web still has publishNotReadyAddresses: true; set it back to false"
pods=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP} {.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the web Pods"
replicas=$(kubectl -n endpoints-lab get deployment web -o jsonpath='{.spec.replicas}' 2>/dev/null) ||
  fail "Deployment web not found in endpoints-lab"
want=$(awk '$2 == "True" {print $1}' <<<"$pods" | sort)
[ "$(grep -c . <<<"$want")" = "$replicas" ] && [ "$(grep -c . <<<"$pods")" = "$replicas" ] ||
  fail "not every web Pod is Ready: remove /tmp/drain from the drained Pod"
slices=$(kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {.conditions.ready}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot read the EndpointSlices of web"
got=$(awk '$2 == "true" {print $1}' <<<"$slices" | sort)
[ "$got" = "$want" ] || fail "web ready endpoints [$(echo $got)] differ from the ready web Pods [$(echo $want)]"
echo "PASS: all web Pods are ready endpoints again and publishNotReadyAddresses is off."
exit 0

#!/bin/bash
# Step 2: GatewayClass eg is accepted by Envoy Gateway, and Gateway infra/web-gw
# is programmed with the ClusterIP of its own Envoy Service as its address.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
gc=$(kubectl get gatewayclass eg \
  -o jsonpath='{.spec.controllerName} {.status.conditions[?(@.type=="Accepted")].status}' 2>/dev/null) ||
  fail "GatewayClass eg not found"
[ "$gc" = "gateway.envoyproxy.io/gatewayclass-controller True" ] ||
  fail "GatewayClass eg is not accepted by gateway.envoyproxy.io/gatewayclass-controller (got '$gc')"
gw=$(kubectl get gateway web-gw -n infra \
  -o jsonpath='{.spec.gatewayClassName} {.status.conditions[?(@.type=="Programmed")].status} {.status.conditions[?(@.type=="Programmed")].reason}' 2>/dev/null) ||
  fail "Gateway web-gw not found in infra"
read -r class programmed reason <<<"$gw"
[ "$class" = eg ] || fail "web-gw uses GatewayClass '$class', not eg"
[ "$programmed" = True ] || fail "web-gw is not programmed (Programmed=$programmed, reason $reason): give it an address it can get"
addr=$(kubectl get gateway web-gw -n infra -o jsonpath='{.status.addresses[0].value}' 2>/dev/null) ||
  fail "cannot read the address of web-gw"
[ -n "$addr" ] || fail "web-gw has no address"
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=web-gw,gateway.envoyproxy.io/owning-gateway-namespace=infra \
  -o jsonpath='{range .items[*]}{.spec.type} {.spec.clusterIP}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the Envoy Service of web-gw"
[ "$(grep -c . <<<"$svc")" = 1 ] || fail "expected one Envoy Service for web-gw, found: [$svc]"
[ "$svc" = "ClusterIP $addr" ] || fail "the Envoy Service of web-gw is '$svc', expected 'ClusterIP $addr'"
echo "PASS: GatewayClass eg accepted; web-gw programmed at $addr through a ClusterIP Service."
exit 0

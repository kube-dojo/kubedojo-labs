#!/bin/bash
# Step 1: the Gateway API CRDs are established and Envoy Gateway v1.10.0 runs.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
for crd in gatewayclasses gateways httproutes referencegrants; do
  est=$(kubectl get crd "$crd.gateway.networking.k8s.io" \
    -o jsonpath='{.status.conditions[?(@.type=="Established")].status}' 2>/dev/null) ||
    fail "CRD $crd.gateway.networking.k8s.io not found: apply the Envoy Gateway release file"
  [ "$est" = True ] || fail "CRD $crd.gateway.networking.k8s.io is not Established"
done
image=$(kubectl -n envoy-gateway-system get deployment envoy-gateway \
  -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null) ||
  fail "Deployment envoy-gateway not found in envoy-gateway-system"
[ "$image" = envoyproxy/gateway:v1.10.0 ] || fail "envoy-gateway runs '$image', not envoyproxy/gateway:v1.10.0"
ready=$(kubectl -n envoy-gateway-system get deployment envoy-gateway -o jsonpath='{.status.readyReplicas}' 2>/dev/null) ||
  fail "cannot read the envoy-gateway Deployment status"
[ "${ready:-0}" -ge 1 ] 2>/dev/null || fail "envoy-gateway has no ready replica: the controller is not running"
echo "PASS: Gateway API CRDs established; Envoy Gateway v1.10.0 has $ready ready replica(s)."
exit 0

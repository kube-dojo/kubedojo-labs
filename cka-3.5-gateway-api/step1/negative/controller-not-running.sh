#!/bin/bash
# Leaves only controller-running unmet in its controller half: the release file
# is applied, so every CRD is established, but the controller is scaled to zero.
set -euo pipefail
file="$HOME/envoy-gateway-v1.10.0-install.yaml"
curl -fsSL --max-time 60 -o "$file" https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
echo "f87f4d59b983aa760da52a2a0002c612028106fe69beefdf3d30cfb03905944e  $file" | sha256sum --check --strict
kubectl apply --server-side -f "$file" >/dev/null
for crd in gatewayclasses gateways httproutes referencegrants; do
  kubectl wait --for=condition=Established "crd/$crd.gateway.networking.k8s.io" --timeout=60s
done
kubectl -n envoy-gateway-system scale deployment envoy-gateway --replicas=0
kd-wait '' kubectl -n envoy-gateway-system get deployment envoy-gateway -o jsonpath='{.status.readyReplicas}'

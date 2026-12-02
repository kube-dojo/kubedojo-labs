#!/bin/bash
set -euo pipefail
file="$HOME/envoy-gateway-v1.10.0-install.yaml"
curl -fsSL --max-time 60 -o "$file" https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
echo "f87f4d59b983aa760da52a2a0002c612028106fe69beefdf3d30cfb03905944e  $file" | sha256sum --check --strict
kubectl apply --server-side -f "$file"
kubectl -n envoy-gateway-system wait deployment/envoy-gateway --for=condition=Available --timeout=110s

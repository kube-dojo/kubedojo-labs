#!/bin/bash
# Leaves only web-gw-programmed unmet: GatewayClass eg is accepted and web-gw
# exists with the same listener, but without infrastructure.parametersRef, so
# Envoy Gateway asks for a LoadBalancer Service that the cluster cannot serve.
set -euo pipefail
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: eg
spec:
  controllerName: gateway.envoyproxy.io/gatewayclass-controller
YAML
kubectl wait gatewayclass/eg --for=condition=Accepted --timeout=110s
kubectl apply -n infra -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: web-gw
spec:
  gatewayClassName: eg
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Selector
        selector:
          matchLabels:
            gateway-access: "true"
YAML
kubectl wait gateway/web-gw -n infra --for=condition=Programmed=false --timeout=110s
kd-wait LoadBalancer kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=web-gw -o jsonpath='{.items[*].spec.type}'

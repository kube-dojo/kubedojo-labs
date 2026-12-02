#!/bin/bash
# expect-exit: 0
# expect-output: ^gatewayclass\.gateway\.networking\.k8s\.io/eg created$
# expect-output: ^gatewayclass\.gateway\.networking\.k8s\.io/nobody-owns-this created$
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: eg
spec:
  controllerName: gateway.envoyproxy.io/gatewayclass-controller
---
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: nobody-owns-this
spec:
  controllerName: example.com/no-such-controller
EOF

# expect-exit: 0
# expect-output: ^gatewayclass\.gateway\.networking\.k8s\.io/eg condition met$
kubectl wait gatewayclass/eg --for=condition=Accepted --timeout=110s

# expect-exit: 0
# expect-output: ^eg\s+gateway\.envoyproxy\.io/gatewayclass-controller\s+True\s
# expect-output: ^nobody-owns-this\s+example\.com/no-such-controller\s+Unknown\s
kubectl get gatewayclass

# expect-exit: 0
# expect-output: ^gatewayclass\.gateway\.networking\.k8s\.io "nobody-owns-this" deleted
kubectl delete gatewayclass nobody-owns-this

# expect-exit: 0
# expect-output: ^gateway\.gateway\.networking\.k8s\.io/demo-lb created$
kubectl apply -n infra -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: demo-lb
spec:
  gatewayClassName: eg
  listeners:
  - name: http
    protocol: HTTP
    port: 80
EOF

# expect-exit: 0
# expect-output: ^gateway\.gateway\.networking\.k8s\.io/demo-lb condition met$
kubectl wait gateway/demo-lb -n infra --for=condition=Programmed=false --timeout=110s

# expect-exit: 0
# expect-output: ^Accepted=True Accepted: 
# expect-output: ^Programmed=False AddressNotAssigned: No addresses have been assigned to the Gateway
kubectl get gateway demo-lb -n infra -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'

# expect-exit: 0
# expect-output: ^PASS: LoadBalancer$
kd-wait LoadBalancer kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=demo-lb -o jsonpath='{.items[*].spec.type}'

# expect-exit: 0
# expect-output: ^envoy-infra-demo-lb-\S+\s+LoadBalancer\s+\S+\s+<pending>\s
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=demo-lb

# expect-exit: 0
# expect-output: ^gateway\.gateway\.networking\.k8s\.io "demo-lb" deleted
kubectl delete gateway demo-lb -n infra

# expect-exit: 0
# expect-output: ^envoyproxy\.gateway\.envoyproxy\.io/cluster-ip-proxy created$
# expect-output: ^gateway\.gateway\.networking\.k8s\.io/web-gw created$
kubectl apply -n infra -f - <<'EOF'
apiVersion: gateway.envoyproxy.io/v1alpha1
kind: EnvoyProxy
metadata:
  name: cluster-ip-proxy
spec:
  provider:
    type: Kubernetes
    kubernetes:
      envoyService:
        type: ClusterIP
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: web-gw
spec:
  gatewayClassName: eg
  infrastructure:
    parametersRef:
      group: gateway.envoyproxy.io
      kind: EnvoyProxy
      name: cluster-ip-proxy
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
EOF

# expect-exit: 0
# expect-output: ^gateway\.gateway\.networking\.k8s\.io/web-gw condition met$
kubectl wait gateway/web-gw -n infra --for=condition=Programmed --timeout=110s

# expect-exit: 0
# expect-output: ^web-gw\s+eg\s+\d+\.\d+\.\d+\.\d+\s+True\s
kubectl get gateway web-gw -n infra

# expect-exit: 0
# expect-output: ^envoy-infra-web-gw-\S+\s+ClusterIP\s+\d+\.\d+\.\d+\.\d+\s+<none>\s
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=web-gw

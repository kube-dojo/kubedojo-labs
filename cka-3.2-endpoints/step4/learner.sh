#!/bin/bash
# expect-exit: 0
# expect-output: ^\d+\.\d+\.\d+\.\d+$
IP=$(kubectl -n endpoints-lab get pod "$POD" -o jsonpath='{.status.podIP}') && [ -n "$IP" ] && echo "$IP"

# expect-exit: 0
# expect-output: ^service/external-web created$
# expect-output: ^endpointslice\.discovery\.k8s\.io/external-web-1 created$
kubectl -n endpoints-lab apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: external-web
spec:
  ports:
  - name: http
    port: 80
    targetPort: 80
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: external-web-1
  labels:
    kubernetes.io/service-name: external-web
    endpointslice.kubernetes.io/managed-by: staff
addressType: IPv4
ports:
- name: http
  protocol: TCP
  port: 80
endpoints:
- addresses:
  - "$IP"
  conditions:
    ready: true
EOF

# expect-exit: 0
# expect-output: ^external-web-1\s+IPv4\s+80\s+\d+\.\d+\.\d+\.\d+\s
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=external-web

# expect-exit: 0
# expect-output: ^PASS: <title>Welcome to nginx!</title>$
kd-wait '<title>Welcome to nginx!</title>' kd-title external-web

# expect-exit: 1
# expect-output: ^Warning: v1 Endpoints is deprecated in v1\.33\+; use discovery\.k8s\.io/v1 EndpointSlice$
# expect-output: ^Error from server \(NotFound\): endpoints "external-web" not found$
kubectl -n endpoints-lab get endpoints external-web

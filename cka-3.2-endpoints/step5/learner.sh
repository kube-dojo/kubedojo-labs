#!/bin/bash
# expect-exit: 0
# expect-output: ^service/legacy-web created$
# expect-output: ^Warning: v1 Endpoints is deprecated in v1\.33\+; use discovery\.k8s\.io/v1 EndpointSlice$
# expect-output: ^endpoints/legacy-web created$
kubectl -n endpoints-lab apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: legacy-web
spec:
  ports:
  - name: http
    port: 80
---
apiVersion: v1
kind: Endpoints
metadata:
  name: legacy-web
subsets:
- addresses:
  - ip: "$IP"
  ports:
  - name: http
    port: 80
EOF

# expect-exit: 0
# expect-output: ^PASS: endpointslicemirroring-controller\.k8s\.io$
kd-wait endpointslicemirroring-controller.k8s.io kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=legacy-web \
  -o jsonpath='{.items[*].metadata.labels.endpointslice\.kubernetes\.io/managed-by}'

# expect-exit: 0
# expect-output: ^PASS: <title>Welcome to nginx!</title>$
kd-wait '<title>Welcome to nginx!</title>' kd-title legacy-web

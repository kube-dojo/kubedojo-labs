#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/burstable created$
# expect-output: ^pod/guaranteed created$
# expect-output: ^pod/besteffort created$
kd-res apply --namespace res-lab -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: burstable
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      requests:
        cpu: 50m
        memory: 32Mi
      limits:
        cpu: 100m
        memory: 64Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: guaranteed
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      limits:
        cpu: 100m
        memory: 64Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: besteffort
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
EOF

# expect-exit: 0
# expect-output: ^pod/burstable condition met$
# expect-output: ^pod/guaranteed condition met$
# expect-output: ^pod/besteffort condition met$
# expect-output: ^besteffort BestEffort \{\}\nburstable Burstable \{"limits":\{"cpu":"100m","memory":"64Mi"\},"requests":\{"cpu":"50m","memory":"32Mi"\}\}\nguaranteed Guaranteed \{"limits":\{"cpu":"100m","memory":"64Mi"\},"requests":\{"cpu":"100m","memory":"64Mi"\}\}\n\Z
kd-res wait --namespace res-lab --for=condition=Ready pod/burstable pod/guaranteed pod/besteffort --timeout=90s &&
  kd-res get pods --namespace res-lab \
    -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.qosClass}{" "}{.spec.containers[0].resources}{"\n"}{end}'

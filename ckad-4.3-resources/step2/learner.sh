#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/memory-hog created$
kd-res apply --namespace res-lab -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: memory-hog
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sh', '-c', 'sleep 5 && dd if=/dev/zero of=/dev/null bs=64M']
    resources:
      limits:
        memory: 20Mi
EOF

# expect-exit: 0
# expect-output: ^pod/memory-hog condition met$
# expect-output: ^OOMKilled exit=137 restarts=[1-9][0-9]* qos=Burstable$
kd-res wait --namespace res-lab pod/memory-hog --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}'=OOMKilled &&
  kd-res get pod memory-hog --namespace res-lab -o jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}{" exit="}{.status.containerStatuses[0].lastState.terminated.exitCode}{" restarts="}{.status.containerStatuses[0].restartCount}{" qos="}{.status.qosClass}{"\n"}'

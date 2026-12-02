#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "root-refused" deleted( from sc-lab namespace)?$
kd-sc -n sc-lab delete pod root-refused --timeout=45s

# expect-exit: 0
# expect-output: ^pod/nonroot-ok created$
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: nonroot-ok
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML

# expect-exit: 0
# expect-output: ^pod/nonroot-ok condition met$
kd-sc -n sc-lab wait --for=condition=Ready pod/nonroot-ok --timeout=90s

# expect-exit: 0
# expect-output: ^uid=1000 gid=0\(root\) groups=0\(root\)$
kd-sc -n sc-lab exec nonroot-ok -- timeout 20 id

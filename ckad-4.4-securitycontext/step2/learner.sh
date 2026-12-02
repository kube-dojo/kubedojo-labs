#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/rofs created$
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: rofs
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      readOnlyRootFilesystem: true
    volumeMounts:
    - name: tmp
      mountPath: /tmp
  volumes:
  - name: tmp
    emptyDir: {}
YAML

# expect-exit: 0
# expect-output: ^pod/rofs condition met$
kd-sc -n sc-lab wait --for=condition=Ready pod/rofs --timeout=90s

# expect-exit: 0
# expect-output: ^Refused as expected: touch: /probe: Read-only file system$
kd-sc-refused 'touch: /probe: Read-only file system' kd-sc -n sc-lab exec rofs -- timeout 20 touch /probe

# expect-exit: 0
# expect-output: ^wrote /tmp/probe$
kd-sc -n sc-lab exec rofs -- timeout 20 sh -c 'touch /tmp/probe && echo "wrote /tmp/probe"'

# expect-exit: 0
# expect-output: ^\S+ / \S+ ro(?:,\S+)?\s
# shellcheck disable=SC2016 # awk expands its own field references.
kd-sc -n sc-lab exec rofs -- timeout 20 awk '$2 == "/"' /proc/mounts

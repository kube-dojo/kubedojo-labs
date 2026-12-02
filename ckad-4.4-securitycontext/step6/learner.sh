#!/bin/bash
# expect-exit: 0
# expect-output: ^namespace/sc-restricted labeled$
kd-sc label namespace sc-restricted pod-security.kubernetes.io/enforce=restricted --overwrite

# expect-exit: 0
# expect-output: "pod-security\.kubernetes\.io/enforce":"restricted"
kd-sc get namespace sc-restricted -o jsonpath='{.metadata.labels}{"\n"}'

# expect-exit: 0
# expect-output: ^Refused as expected: .*pods "half-hardened" is forbidden: violates PodSecurity "restricted:latest"
# expect-output: allowPrivilegeEscalation != false
# expect-output: unrestricted capabilities
# expect-output: seccompProfile
kd-sc-restricted <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: half-hardened
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML

# expect-exit: 0
# expect-output: ^No resources found in sc-restricted namespace\.$
kd-sc -n sc-restricted get pods

# expect-exit: 0
# expect-output: ^pod/restricted-ok created$
kd-sc -n sc-restricted apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: restricted-ok
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 3000
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ['ALL']
    volumeMounts:
    - name: tmp
      mountPath: /tmp
  volumes:
  - name: tmp
    emptyDir: {}
YAML

# expect-exit: 0
# expect-output: ^pod/restricted-ok condition met$
kd-sc -n sc-restricted wait --for=condition=Ready pod/restricted-ok --timeout=90s

# expect-exit: 0
# expect-output: ^uid=1000 gid=3000 groups=3000$
kd-sc -n sc-restricted exec restricted-ok -- timeout 20 id

# expect-exit: 0
# expect-output: ^CapEff:[ \t]+0000000000000000$
# expect-output: ^NoNewPrivs:[ \t]+1$
# expect-output: ^Seccomp:[ \t]+2$
kd-sc -n sc-restricted exec restricted-ok -- timeout 20 grep -E '^(CapEff|NoNewPrivs|Seccomp):' /proc/1/status

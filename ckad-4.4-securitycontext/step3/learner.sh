#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/caps created$
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: caps
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: root-default
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
  - name: root-drop-all
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      capabilities:
        drop: ['ALL']
  - name: root-net-bind
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      capabilities:
        drop: ['ALL']
        add: ['NET_BIND_SERVICE']
  - name: nonroot-net-bind
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      runAsUser: 1000
      allowPrivilegeEscalation: false
      capabilities:
        drop: ['ALL']
        add: ['NET_BIND_SERVICE']
YAML

# expect-exit: 0
# expect-output: ^pod/caps condition met$
kd-sc -n sc-lab wait --for=condition=Ready pod/caps --timeout=90s

# expect-exit: 0
# expect-output: ^CapEff:[ \t]+00000000a80425fb$
# expect-output: ^CapBnd:[ \t]+00000000a80425fb$
kd-sc -n sc-lab exec caps -c root-default -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status

# expect-exit: 0
# expect-output: ^CapEff:[ \t]+0000000000000000$
# expect-output: ^CapBnd:[ \t]+0000000000000000$
kd-sc -n sc-lab exec caps -c root-drop-all -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status

# expect-exit: 0
# expect-output: ^CapEff:[ \t]+0000000000000400$
# expect-output: ^CapBnd:[ \t]+0000000000000400$
kd-sc -n sc-lab exec caps -c root-net-bind -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status

# expect-exit: 0
# expect-output: ^CapEff:[ \t]+0000000000000000$
# expect-output: ^CapBnd:[ \t]+0000000000000400$
kd-sc -n sc-lab exec caps -c nonroot-net-bind -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status

# expect-exit: 0
# expect-output: ^0$
kd-sc -n sc-lab exec caps -c nonroot-net-bind -- timeout 20 cat /proc/sys/net/ipv4/ip_unprivileged_port_start

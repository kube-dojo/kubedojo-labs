#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "memory-hog" deleted( from res-lab namespace)?$
kd-res delete pod memory-hog --namespace res-lab

# expect-exit: 0
# expect-output: ^pod/too-big created$
kd-res apply --namespace res-lab -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: too-big
spec:
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      requests:
        cpu: "1000"
        memory: 32Mi
EOF

# expect-exit: 0
# expect-output: ^pod/too-big condition met$
# expect-output: ^Pending Unschedulable: 0/1 nodes are available: 1 Insufficient cpu\.
kd-res wait --namespace res-lab --for=condition=PodScheduled=false pod/too-big --timeout=90s &&
  kd-res get pod too-big --namespace res-lab \
    -o jsonpath='{.status.phase}{" "}{.status.conditions[?(@.type=="PodScheduled")].reason}{": "}{.status.conditions[?(@.type=="PodScheduled")].message}{"\n"}'

# expect-exit: 0
# expect-output: ^node: \S+$
node=$(kd-res get nodes -o jsonpath='{.items[0].metadata.name}') && echo "node: $node"

# expect-exit: 0
# expect-output: \Aallocatable cpu=[0-9]+m? memory=[0-9]+[KMG]?i?\n\Z
kd-res get node "$node" -o jsonpath='allocatable cpu={.status.allocatable.cpu} memory={.status.allocatable.memory}{"\n"}'

# expect-exit: 0
# expect-output: ^Allocated resources:$
# expect-output: ^ +cpu +[0-9]+m? \([0-9]+%\) +[0-9]+m? \([0-9]+%\)$
# expect-output: ^ +memory +[0-9]+[KMG]?i? \([0-9]+%\) +[0-9]+[KMG]?i? \([0-9]+%\)$
kd-res describe node "$node" | grep -A8 'Allocated resources'

# expect-exit: 0
# expect-output: ^0/1 nodes are available: 1 Insufficient cpu\.
kd-res-events too-big FailedScheduling

# expect-exit: 0
# expect-output: ^pod "too-big" deleted( from res-lab namespace)?$
kd-res delete pod too-big --namespace res-lab

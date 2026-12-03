# Read the scheduler's message for an oversized request

You recorded the OOM kill, so delete `memory-hog` first, as the module does at the end of its Task 2.

```bash
kd-res delete pod memory-hog --namespace res-lab
```

Expect `pod "memory-hog" deleted from res-lab namespace` (a `kubectl` client older than the module's prints `pod "memory-hog" deleted`).

Now create a Pod that requests 1000 CPU cores, far more than a lab node has, and read why it stays Pending. Predict the first words of the message before running the block.

```bash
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
kd-res wait --namespace res-lab --for=condition=PodScheduled=false pod/too-big --timeout=90s &&
  kd-res get pod too-big --namespace res-lab \
    -o jsonpath='{.status.phase}{" "}{.status.conditions[?(@.type=="PodScheduled")].reason}{": "}{.status.conditions[?(@.type=="PodScheduled")].message}{"\n"}'
node=$(kd-res get nodes -o jsonpath='{.items[0].metadata.name}') && echo "node: $node"
kd-res get node "$node" -o jsonpath='allocatable cpu={.status.allocatable.cpu} memory={.status.allocatable.memory}{"\n"}'
kd-res describe node "$node" | grep -A8 'Allocated resources'
kd-res-events too-big FailedScheduling
```

Expect `pod/too-big created` and `pod/too-big condition met`. The next line starts with `Pending Unschedulable: 0/1 nodes are available: 1 Insufficient cpu.` and continues with what preemption found. The node line prints the node's allocatable CPU (the number of CPUs the node offers) and memory, and the `Allocated resources` section lists the CPU and memory requests and limits of the Pods already on the node, including the `50m` and `100m` CPU requests from step 1 and the system Pods. The `FailedScheduling` event carries the same message as the condition. A request larger than allocatable can never fit, however idle the node is.

The module names its single kind node `<cluster name>-control-plane`; here `node` holds the first node the cluster lists. The `0/1` count and the per-node reasons describe the module's one-node kind cluster. A hosted cluster with more nodes, or with a tainted node, reports its own count and adds a reason for each node.

Delete the Pod to clear the exercise object. Kubernetes 1.37 also accepts an in-place resize of a Pod that has not been scheduled yet, so outside this exercise a smaller CPU request submitted through `--subresource resize` would let the scheduler retry the same Pod instead of replacing it:

```bash
kd-res delete pod too-big --namespace res-lab
```

Expect `pod "too-big" deleted from res-lab namespace`.

The check requires that `memory-hog` and `too-big` are gone, that every node's allocatable CPU is below 1000 cores, and that the scheduler's `FailedScheduling` event for `too-big` reports none of the cluster's nodes available, with `Insufficient cpu` among the reasons. Events stay in the API for an hour after the Pod is deleted.

Record the `Unschedulable` message and the node's allocatable CPU, and explain why raising a limit could not make this Pod schedule.

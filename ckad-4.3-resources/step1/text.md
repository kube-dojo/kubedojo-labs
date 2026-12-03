# Read the stored resources and QoS class

Create three Pods in `res-lab`: `burstable` with requests below its limits, `guaranteed` with CPU and memory limits but no requests, and `besteffort` with no resources. Before running the block, predict the QoS class of each Pod and the requests the API server stores for `guaranteed`.

```bash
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
kd-res wait --namespace res-lab --for=condition=Ready pod/burstable pod/guaranteed pod/besteffort --timeout=90s &&
  kd-res get pods --namespace res-lab \
    -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.qosClass}{" "}{.spec.containers[0].resources}{"\n"}{end}'
```

Expect three `pod/<name> created` lines, then `condition met` for each Pod once the image is pulled. The last command prints one line per Pod, in name order:

```text
besteffort BestEffort {}
burstable Burstable {"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"50m","memory":"32Mi"}}
guaranteed Guaranteed {"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"100m","memory":"64Mi"}}
```

`guaranteed` has requests you never wrote: the API server copied each limit into the missing request, which made every request equal its limit. If the `wait` times out, read `kd-res describe pod --namespace res-lab <name>` for an image pull or scheduling problem before going on. The module allows 180 seconds for the wait; the lab uses 90 to fit its command time limit.

The check reads each Pod's stored resources and `status.qosClass` from the API. An admission plugin on the hosted backend that adds defaults would change these values; `res-lab` has no LimitRange of its own.

Explain why `guaranteed` is Guaranteed without a `requests` block in its manifest.

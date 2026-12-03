# Prove an OOM kill from the container's status

Create a Pod whose container waits five seconds and then runs `dd` with a 64 MiB block size. `dd` allocates a buffer the size of one block and fills it from `/dev/zero`, so the process needs about 64 MiB while its memory limit is `20Mi`. The Kubernetes node end-to-end tests use the same BusyBox `dd` technique to trigger OOM kills. Predict the termination reason and whether the Pod's QoS class is Burstable or Guaranteed.

```bash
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
kd-res wait --namespace res-lab pod/memory-hog --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}'=OOMKilled &&
  kd-res get pod memory-hog --namespace res-lab -o jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}{" exit="}{.status.containerStatuses[0].lastState.terminated.exitCode}{" restarts="}{.status.containerStatuses[0].restartCount}{" qos="}{.status.qosClass}{"\n"}'
```

Expect `pod/memory-hog created`, then `pod/memory-hog condition met` once the container has been killed and restarted at least once (usually within a minute), and a line such as `OOMKilled exit=137 restarts=1 qos=Burstable`; the restart count grows while the Pod keeps crashing. The wait reads the container's previous termination from the Pod's status and gives up after 90 seconds (the module allows 180) with a nonzero exit status, so the second command runs only when the reason really is `OOMKilled`. The Pod is Burstable because the copied memory request equals the limit but CPU has neither.

`kd-res get pod memory-hog --namespace res-lab` meanwhile shows a status such as `OOMKilled` or `CrashLoopBackOff`; treat that column as a hint and the `reason` field as the proof. The check reads the same `lastState.terminated` fields, the restart count and the stored limit.

How the kernel's OOM kill reaches `lastState.terminated.reason` depends on the node's cgroup version and container runtime, which this lab did not verify on the hosted backend; the module's result is from a cgroup v2 kind node.

Keep `memory-hog` for now. You delete it at the start of the next step, as the module does once the result is recorded. Explain why exit code `137` alone would not prove an OOM kill.

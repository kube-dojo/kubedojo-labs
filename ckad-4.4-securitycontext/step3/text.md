# Compare effective and bounding capabilities

Predict `CapEff` and `CapBnd` for all four containers. Create Pod `caps` in `sc-lab`. Each container has its own process namespace, so read the fields for its `sleep` process at PID 1.

```bash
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
kd-sc -n sc-lab wait --for=condition=Ready pod/caps --timeout=90s
kd-sc -n sc-lab exec caps -c root-default -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status
kd-sc -n sc-lab exec caps -c root-drop-all -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status
kd-sc -n sc-lab exec caps -c root-net-bind -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status
kd-sc -n sc-lab exec caps -c nonroot-net-bind -- timeout 20 grep -E '^Cap(Eff|Bnd):' /proc/1/status
kd-sc -n sc-lab exec caps -c nonroot-net-bind -- timeout 20 cat /proc/sys/net/ipv4/ip_unprivileged_port_start
```

| Container | Kind 1.37 effective mask | Kind 1.37 bounding mask |
| --- | --- | --- |
| `root-default` | `00000000a80425fb` | `00000000a80425fb` |
| `root-drop-all` | `0000000000000000` | `0000000000000000` |
| `root-net-bind` | `0000000000000400` | `0000000000000400` |
| `nonroot-net-bind` | `0000000000000000` | `0000000000000400` |

`0400` is bit 10, `NET_BIND_SERVICE`. The non-root process has that bit in its bounding set and an empty effective set. Containerd in the module's kind cluster reports `ip_unprivileged_port_start = 0`, so a process can bind port 80 without an effective capability there. Read the actual threshold before drawing that conclusion for the hosted cluster. Its default capability mask may also differ. A refusal at admission prevents the comparison.

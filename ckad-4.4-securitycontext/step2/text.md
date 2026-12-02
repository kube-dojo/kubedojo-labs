# Prove the read-only root and writable volume

Create Pod `rofs` in `sc-lab` with `readOnlyRootFilesystem: true` and an `emptyDir` at `/tmp`. The BusyBox process runs as root. Predict which write the root mount will refuse.

```bash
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
kd-sc -n sc-lab wait --for=condition=Ready pod/rofs --timeout=90s
kd-sc-refused 'touch: /probe: Read-only file system' kd-sc -n sc-lab exec rofs -- timeout 20 touch /probe
kd-sc -n sc-lab exec rofs -- timeout 20 sh -c 'touch /tmp/probe && echo "wrote /tmp/probe"'
kd-sc -n sc-lab exec rofs -- timeout 20 awk '$2 == "/"' /proc/mounts
```

The first write must fail with `touch: /probe: Read-only file system`, followed by `command terminated with exit code 1`. The second prints `wrote /tmp/probe`. The line for `/` in `/proc/mounts` has the `ro` mount option. Kind 1.37 uses an `overlay` root here. The hosted runtime may use another filesystem type. If Pod Security or another plugin refuses the root Pod, the write test cannot run.

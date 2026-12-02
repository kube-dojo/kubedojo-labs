# Replace the refused Pod with a numeric UID

Create a replacement because a Pod's SecurityContext cannot be changed in place. Delete `root-refused`, then create `nonroot-ok` in `sc-lab` with `runAsNonRoot: true`, `runAsUser: 1000` and no `runAsGroup`. Confirm the Pod becomes Ready and read its identity.

```bash
kd-sc -n sc-lab delete pod root-refused --timeout=45s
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
kd-sc -n sc-lab wait --for=condition=Ready pod/nonroot-ok --timeout=90s
kd-sc -n sc-lab exec nonroot-ok -- timeout 20 id
```

The module's kind 1.37 runtime prints `uid=1000 gid=0(root) groups=0(root)`. BusyBox has no account for UID 1000, and containerd uses GID 0 when the manifest leaves `runAsGroup` unset. Check what the hosted runtime reports. A refusal at admission prevents the replacement from reaching the kubelet.

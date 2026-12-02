# Read process identity and the volume group

Create Pod `ids` in `sc-lab` with UID 1000, primary GID 3000, `fsGroup: 2000`, and an `emptyDir` mounted at `/data`. Predict what `id` will show and which group will own the directory and the file you create.

```bash
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: ids
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
    fsGroup: 2000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    emptyDir: {}
YAML
kd-sc -n sc-lab wait --for=condition=Ready pod/ids --timeout=90s
kd-sc -n sc-lab exec ids -- timeout 20 id
kd-sc -n sc-lab exec ids -- timeout 20 stat -c '%u %g %A %n' /data
kd-sc -n sc-lab exec ids -- timeout 20 sh -c 'touch /data/probe && stat -c "%u %g %A %n" /data/probe'
kd-sc -n sc-lab get pod ids -o jsonpath='{.status.containerStatuses[0].user.linux}{"\n"}'
```

Expect UID 1000, primary GID 3000 and groups 2000 and 3000, in either order. The directory appears as `0 2000 drwxrwsrwx /data`. The kubelet changes the group and sets the setgid bit, so the file appears as `1000 2000 -rw-r--r-- /data/probe`.

Kubernetes 1.37 with the module's runtime records the same identity under `.status.containerStatuses[0].user.linux`. If the hosted runtime leaves this field empty, use `id` as the proof. If admission refuses the Pod, read the reported policy before continuing.

#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/ids created$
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

# expect-exit: 0
# expect-output: ^pod/ids condition met$
kd-sc -n sc-lab wait --for=condition=Ready pod/ids --timeout=90s

# expect-exit: 0
# expect-output: ^uid=1000 gid=3000 groups=(2000,3000|3000,2000)$
kd-sc -n sc-lab exec ids -- timeout 20 id

# expect-exit: 0
# expect-output: ^0 2000 drwxrwsrwx /data$
kd-sc -n sc-lab exec ids -- timeout 20 stat -c '%u %g %A %n' /data

# expect-exit: 0
# expect-output: ^1000 2000 -rw-r--r-- /data/probe$
kd-sc -n sc-lab exec ids -- timeout 20 sh -c 'touch /data/probe && stat -c "%u %g %A %n" /data/probe'

# expect-exit: 0
kd-sc -n sc-lab get pod ids -o jsonpath='{.status.containerStatuses[0].user.linux}{"\n"}'

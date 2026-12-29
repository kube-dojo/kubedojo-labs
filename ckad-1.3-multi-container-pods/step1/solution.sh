#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: full-pattern
  namespace: multi-lab
spec:
  initContainers:
  - name: config-init
    image: busybox
    command: ['sh', '-c', 'echo "Welcome to CKAD!" > /data/index.html && echo "Configuration written"']
    volumeMounts:
    - {name: html, mountPath: /data}
  containers:
  - name: nginx
    image: nginx
    ports: [{containerPort: 80}]
    volumeMounts:
    - {name: html, mountPath: /usr/share/nginx/html}
  - name: monitor
    image: busybox
    command: ['sh', '-c', 'while true; do cat /data/index.html; sleep 10; done']
    volumeMounts:
    - {name: html, mountPath: /data}
  volumes:
  - {name: html, emptyDir: {}}
YAML
kubectl wait -n multi-lab --for=condition=Ready pod/full-pattern --timeout=90s
kubectl logs -n multi-lab full-pattern -c config-init
kubectl exec -n multi-lab full-pattern -c monitor -- wget -qO- http://127.0.0.1/
# Poll the monitor logs from the child shell.
# shellcheck disable=SC2016
timeout 30 bash -c '
  until [[ $(kubectl logs -n multi-lab full-pattern -c monitor | grep -Fxc "Welcome to CKAD!") -ge 2 ]]; do
    sleep 1
  done'

#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: shared-vol
  namespace: multi-lab
spec:
  containers:
  - name: writer
    image: busybox:1.36
    command: ["sh", "-c", "while true; do date >> /shared/log.txt; sleep 5; done"]
    volumeMounts:
    - {name: shared, mountPath: /shared}
  - name: reader
    image: busybox:1.36
    command: ["sh", "-c", "until test -s /shared/log.txt; do sleep 1; done; exec tail -F /shared/log.txt"]
    volumeMounts:
    - {name: shared, mountPath: /shared}
  volumes:
  - {name: shared, emptyDir: {}}
YAML
kubectl wait -n multi-lab --for=condition=Ready pod/shared-vol --timeout=90s
# Poll the reader logs from the child shell.
# shellcheck disable=SC2016
timeout 30 bash -c '
  until [[ $(kubectl logs -n multi-lab shared-vol -c reader | wc -l) -ge 2 ]]; do
    sleep 1
  done'

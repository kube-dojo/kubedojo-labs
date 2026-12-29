#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: adapter-pod
  namespace: multi-lab
spec:
  containers:
  - name: app
    image: busybox:1.36
    command:
    - sh
    - -c
    - |
      while true; do
        echo "$(date +%s) cpu_usage $((RANDOM % 100))" >> /metrics/raw.log
        sleep 5
      done
    volumeMounts:
    - {name: metrics, mountPath: /metrics}
  - name: transformer
    image: busybox:1.36
    command:
    - sh
    - -c
    - |
      until test -s /metrics/raw.log; do sleep 1; done
      tail -f /metrics/raw.log | while read -r line; do
        echo "METRIC: $line" >> /metrics/formatted.log
      done
    volumeMounts:
    - {name: metrics, mountPath: /metrics}
  volumes:
  - {name: metrics, emptyDir: {}}
YAML
kubectl wait -n multi-lab --for=condition=Ready pod/adapter-pod --timeout=90s
# Expand the file count in the transformer.
# shellcheck disable=SC2016
kubectl exec -n multi-lab adapter-pod -c transformer -- timeout 30 sh -c '
  until test -s /metrics/formatted.log && test "$(wc -l < /metrics/formatted.log)" -ge 2; do
    sleep 1
  done'

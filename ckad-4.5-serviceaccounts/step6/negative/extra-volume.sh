#!/bin/bash
set -euo pipefail
# Mount no credential, but leave a volume in the stored Pod spec.
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: dojo-no-api
spec:
  automountServiceAccountToken: false
  volumes:
  - name: data
    emptyDir: {}
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s

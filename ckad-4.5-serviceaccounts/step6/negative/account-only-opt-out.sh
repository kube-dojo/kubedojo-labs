#!/bin/bash
set -euo pipefail
# No volume or token is injected, but the opt-out is on the ServiceAccount alone.
kubectl --request-timeout=10s -n sa-lab patch serviceaccount default --type=merge -p '{"automountServiceAccountToken":false}'
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: dojo-no-api
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s

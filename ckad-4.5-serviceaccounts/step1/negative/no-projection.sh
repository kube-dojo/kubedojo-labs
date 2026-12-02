#!/bin/bash
set -euo pipefail
# Assign the requested ServiceAccount with projection disabled.
kubectl --request-timeout=10s -n sa-lab create serviceaccount dojo-reader
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: sa-reader
spec:
  serviceAccountName: dojo-reader
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/sa-reader --timeout=80s

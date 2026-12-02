#!/bin/bash
set -euo pipefail
# Put a harmless file at the standard path without declaring any volume.
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: dojo-no-api
spec:
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    securityContext:
      runAsUser: 0
    command:
    - sh
    - -ec
    - |
      dir=/var/run/secrets/kubernetes.io/serviceaccount
      mkdir -p "$dir"
      printf 'fixture\n' > "$dir/token"
      exec sleep 3600
    readinessProbe:
      exec:
        command: [test, -f, /var/run/secrets/kubernetes.io/serviceaccount/token]
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s

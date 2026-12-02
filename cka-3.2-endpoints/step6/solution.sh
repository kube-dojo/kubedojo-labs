#!/bin/bash
set -euo pipefail
kubectl -n endpoints-lab apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
  - port: 80
YAML
kd-wait 3 kd-dns-count web-headless

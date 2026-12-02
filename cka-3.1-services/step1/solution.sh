#!/bin/bash
set -euo pipefail
kubectl -n services-lab apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
  - name: web
    port: 80
    targetPort: http
YAML
kd-wait-ready web 2

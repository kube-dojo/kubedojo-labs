#!/bin/bash
# Leaves only web-service unmet: the Service routes, but targets the number 80
# instead of the container port name http that the task requires.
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
    targetPort: 80
YAML
kd-wait-ready web 2

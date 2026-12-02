#!/bin/bash
# Leaves only headless-service unmet: web-headless selects the web Pods on port
# 80 and every Pod is ready, but the Service receives a ClusterIP.
set -euo pipefail
kubectl -n endpoints-lab apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  selector:
    app: web
  ports:
  - port: 80
YAML
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web-headless \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

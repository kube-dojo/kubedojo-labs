#!/bin/bash
set -euo pipefail
kubectl -n services-lab get service web-np >/dev/null 2>&1 ||
  kubectl -n services-lab expose deployment web --type=NodePort --name=web-np --port=80 --target-port=http
kubectl -n services-lab patch svc web-np --type=json -p '[{"op":"replace","path":"/spec/ports/0/nodePort","value":30080}]'

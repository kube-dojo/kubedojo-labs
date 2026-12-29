#!/bin/bash
set -euo pipefail
helm upgrade web bitnami/nginx -n helm-lab --version 25.2.22 --reuse-values --set replicaCount=3
kubectl rollout status deployment/web-nginx -n helm-lab --timeout=90s
helm history web -n helm-lab
helm get values web -n helm-lab

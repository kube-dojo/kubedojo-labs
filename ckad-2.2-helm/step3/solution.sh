#!/bin/bash
set -euo pipefail
helm history web -n helm-lab
helm rollback web 1 -n helm-lab
kubectl rollout status deployment/web-nginx -n helm-lab --timeout=90s
helm get values web -n helm-lab
helm history web -n helm-lab --show-rollback-revision

#!/bin/bash
set -euo pipefail
helm version
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update bitnami
helm show values bitnami/nginx --version 25.2.22 | grep -E '^(replicaCount|service):|^  type:'
helm install web bitnami/nginx -n helm-lab --version 25.2.22 --set replicaCount=2 --set service.type=ClusterIP
kubectl rollout status deployment/web-nginx -n helm-lab --timeout=90s
helm list -n helm-lab
kubectl get deployment,service web-nginx -n helm-lab

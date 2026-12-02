#!/bin/bash
set -euo pipefail
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.before" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kd-coredns every legacy-api.internal '' 60

#!/bin/bash
# Leaves the restore unproven in the running replicas: the ConfigMap is back to
# the original Corefile, but no replica has loaded it yet (no restart, and the
# kubelet sync plus the reload timer take far longer than the check that
# follows), so the replicas still serve legacy-api.internal -> 10.0.5.100.
set -euo pipefail
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.before" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -

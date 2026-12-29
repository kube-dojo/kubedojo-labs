#!/bin/bash
set -euo pipefail

# Reject false passes with untouched state or names alone, and reject crashes.
# The residual runner executes solutions after setup. Exercise the negative
# cases first, in its disposable cluster and a separate home for fixture files.
reject_all() {
  local scenario=$1 check status
  for check in /scenario/step*/verify.sh; do
    status=0
    bash -e "$check" || status=$?
    if [[ $status != 1 ]]; then
      echo "$scenario: $check returned $status, expected 1" >&2
      exit 1
    fi
    echo "$scenario: $check rejected (exit 1)"
  done
}

HOME=$(mktemp -d)
export HOME
reject_all untouched

kubectl create configmap report-config -n volumes-lab
kubectl create secret generic report-token -n volumes-lab
kubectl run report-stack -n volumes-lab --image=busybox:1.36 --overrides='{"spec":{"nodeSelector":{"lab":"missing"}}}'
cat <<'YAML' | kubectl create -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: report-audit-pvc, namespace: volumes-lab}
spec:
  storageClassName: ""
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 1Mi}}
YAML
touch "$HOME/report-stack.yaml" "$HOME/persistent-output.txt"
reject_all name-only
kubectl delete pod report-stack -n volumes-lab
kubectl delete pvc report-audit-pvc -n volumes-lab
kubectl delete configmap report-config -n volumes-lab
kubectl delete secret report-token -n volumes-lab

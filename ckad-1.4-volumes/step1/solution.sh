#!/bin/bash
set -euo pipefail
kubectl create configmap report-config -n volumes-lab --from-literal=mode=training --from-literal=refresh_seconds=60
kubectl create secret generic report-token -n volumes-lab --from-literal=token=lab-token-123
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: report-audit-pvc
  namespace: volumes-lab
spec:
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 1Gi}}
YAML
kubectl get storageclass
kubectl get pvc report-audit-pvc -n volumes-lab

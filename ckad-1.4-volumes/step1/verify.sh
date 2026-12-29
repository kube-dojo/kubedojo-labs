#!/bin/bash
set -euo pipefail
config=$(kubectl get configmap report-config -n volumes-lab -o json)
jq -e '
  .data.mode == "training" and .data.refresh_seconds == "60"
' <<< "$config" >/dev/null
kubectl get secret report-token -n volumes-lab -o json | jq -e '
  .type == "Opaque" and .data.token == ("lab-token-123" | @base64)
' >/dev/null
claim=$(kubectl get pvc report-audit-pvc -n volumes-lab -o json)
jq -e '
  .spec.accessModes == ["ReadWriteOnce"] and .spec.resources.requests.storage == "1Gi" and
  (.status.phase == "Pending" or .status.phase == "Bound")
' <<< "$claim" >/dev/null
class=$(jq -er '.spec.storageClassName' <<< "$claim")
kubectl get storageclass "$class" -o json | jq -e '
  .metadata.annotations["storageclass.kubernetes.io/is-default-class"] == "true"
' >/dev/null
echo "PASS"

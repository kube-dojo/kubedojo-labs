#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
claim=$(kubectl get pvc report-audit-pvc -n volumes-lab -o json)
jq -e '.status.phase == "Bound" and (.spec.volumeName | length > 0)' <<< "$claim" >/dev/null
pv=$(jq -r '.spec.volumeName' <<< "$claim")
kubectl get pv "$pv" -o json | jq -e --argjson claim "$claim" '
  .status.phase == "Bound" and .spec.claimRef.name == "report-audit-pvc" and
  .spec.claimRef.namespace == "volumes-lab" and .spec.claimRef.uid == $claim.metadata.uid
' >/dev/null
pod=$(kubectl get pod report-stack -n volumes-lab -o json)
jq -e '
  any(.status.conditions[]?; .type == "Ready" and .status == "True") and
  any(.spec.volumes[]; .name == "generated-site" and .emptyDir != null) and
  any(.spec.volumes[]; .name == "audit" and .persistentVolumeClaim.claimName == "report-audit-pvc") and
  any(.spec.containers[]; .name == "web" and
      any(.volumeMounts[]; .name == "audit" and .mountPath == "/audit") and
      any(.volumeMounts[]; .name == "generated-site" and .mountPath == "/usr/share/nginx/html"))
' <<< "$pod" >/dev/null
uid=$(jq -er '.metadata.uid' <<< "$pod")
kubectl exec -n volumes-lab report-stack -c web -- test ! -e /usr/share/nginx/html/sentinel.txt
previous=$(kubectl exec -n volumes-lab report-stack -c web -- cat /audit/sentinel.txt)
[[ $previous =~ ^[0-9a-f-]{36}$ && $previous != "$uid" ]]
kubectl exec -n volumes-lab report-stack -c web -- cat /audit/runs.log | cmp - "$USER_HOME/persistent-output.txt"
[[ $(tail -n 2 "$USER_HOME/persistent-output.txt") == "pod-uid=$previous"$'\n'"pod-uid=$uid" ]]
echo "PASS"

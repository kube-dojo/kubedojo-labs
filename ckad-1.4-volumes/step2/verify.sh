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
  def mount($name; $path): any(.volumeMounts[]; .name == $name and .mountPath == $path);
  .status.phase == "Running" and
  any(.status.conditions[]?; .type == "Ready" and .status == "True") and
  .spec.securityContext.fsGroup == 1000 and
  any(.spec.volumes[]; .name == "generated-site" and .emptyDir != null) and
  any(.spec.volumes[]; .name == "report-config" and .configMap.name == "report-config") and
  any(.spec.volumes[]; .name == "report-token" and .secret.secretName == "report-token" and .secret.defaultMode == 256) and
  any(.spec.volumes[]; .name == "audit" and .persistentVolumeClaim.claimName == "report-audit-pvc") and
  any(.spec.initContainers[]; .name == "write-report" and .image == "busybox:1.36" and
      any(.env[]?; .name == "POD_UID" and .valueFrom.fieldRef.fieldPath == "metadata.uid") and
      mount("generated-site"; "/site") and mount("audit"; "/audit") and
      any(.volumeMounts[]; .name == "report-config" and .mountPath == "/config" and .readOnly) and
      any(.volumeMounts[]; .name == "report-token" and .mountPath == "/secret" and .readOnly)) and
  any(.status.initContainerStatuses[]; .name == "write-report" and .state.terminated.exitCode == 0) and
  (.spec.containers | length == 1) and
  any(.spec.containers[]; .name == "web" and .image == "nginx:1.27-alpine" and
      mount("generated-site"; "/usr/share/nginx/html") and mount("audit"; "/audit") and
      all(.volumeMounts[]; .name != "report-token" and .name != "report-config"))
' <<< "$pod" >/dev/null
kubectl create --dry-run=client --validate=false -f "$USER_HOME/report-stack.yaml" -o json | jq -e --argjson pod "$pod" '
  .kind == "Pod" and .metadata.name == $pod.metadata.name and .metadata.namespace == "volumes-lab" and
  .spec.initContainers[0].command == $pod.spec.initContainers[0].command and
  .spec.containers[0].image == $pod.spec.containers[0].image and
  any(.spec.volumes[]; .name == "audit" and .persistentVolumeClaim.claimName == "report-audit-pvc")
' >/dev/null
report=$(kubectl exec -n volumes-lab report-stack -c web -- cat /usr/share/nginx/html/index.html)
cmp <(printf '%s\n' "$report") - <<'EXPECTED'
<h1>KubeDojo Volume Lab</h1>
<p>Mode: training</p>
<p>Refresh: 60s</p>
<p>Token length: 13</p>
EXPECTED
uid=$(jq -er '.metadata.uid' <<< "$pod")
kubectl exec -n volumes-lab report-stack -c web -- grep -Fxq "pod-uid=$uid" /audit/runs.log
echo "PASS"

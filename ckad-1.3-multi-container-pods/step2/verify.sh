#!/bin/bash
set -euo pipefail
pod=$(kubectl get pod shared-vol -n multi-lab -o json)
jq -e '
  def container($name):
    .name == $name and .image == "busybox:1.36" and
    any(.volumeMounts[]?; .name == "shared" and .mountPath == "/shared");
  .status.phase == "Running" and
  any(.status.conditions[]?; .type == "Ready" and .status == "True") and
  any(.spec.volumes[]; .name == "shared" and .emptyDir != null) and
  (.spec.containers | length == 2) and
  any(.spec.containers[]; container("writer")) and
  any(.spec.containers[]; container("reader"))
' <<< "$pod" >/dev/null
logs=$(kubectl logs -n multi-lab shared-vol -c reader --tail=2)
mapfile -t lines <<< "$logs"
[[ ${#lines[@]} == 2 && ${lines[0]} != "${lines[1]}" ]]
file=$(kubectl exec -n multi-lab shared-vol -c writer -- cat /shared/log.txt)
for line in "${lines[@]}"; do
  date -d "$line" >/dev/null
  grep -Fxq "$line" <<< "$file"
done
echo "PASS"

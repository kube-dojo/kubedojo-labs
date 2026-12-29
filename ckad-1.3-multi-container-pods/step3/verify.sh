#!/bin/bash
set -euo pipefail
pod=$(kubectl get pod adapter-pod -n multi-lab -o json)
jq -e '
  def container($name):
    .name == $name and .image == "busybox:1.36" and
    any(.volumeMounts[]?; .name == "metrics" and .mountPath == "/metrics");
  .status.phase == "Running" and
  any(.status.conditions[]?; .type == "Ready" and .status == "True") and
  any(.spec.volumes[]; .name == "metrics" and .emptyDir != null) and
  (.spec.containers | length == 2) and
  any(.spec.containers[]; container("app")) and
  any(.spec.containers[]; container("transformer"))
' <<< "$pod" >/dev/null
formatted=$(kubectl exec -n multi-lab adapter-pod -c transformer -- tail -n 2 /metrics/formatted.log)
raw=$(kubectl exec -n multi-lab adapter-pod -c app -- cat /metrics/raw.log)
mapfile -t lines <<< "$formatted"
[[ ${#lines[@]} == 2 && ${lines[0]} != "${lines[1]}" ]]
for line in "${lines[@]}"; do
  [[ $line =~ ^METRIC:\ [0-9]+\ cpu_usage\ [0-9]{1,2}$ ]]
  grep -Fxq "${line#METRIC: }" <<< "$raw"
done
echo "PASS"

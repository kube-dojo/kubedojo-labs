#!/bin/bash
set -euo pipefail
pod=$(kubectl get pod full-pattern -n multi-lab -o json)
jq -e '
  def mount($path): any(.volumeMounts[]?; .name == "html" and .mountPath == $path);
  .status.phase == "Running" and
  any(.status.conditions[]?; .type == "Ready" and .status == "True") and
  any(.spec.volumes[]; .name == "html" and .emptyDir != null) and
  (.spec.initContainers | length == 1) and
  any(.spec.initContainers[]; .name == "config-init" and .image == "busybox" and
      .restartPolicy != "Always" and mount("/data")) and
  any(.status.initContainerStatuses[]; .name == "config-init" and
      .state.terminated.reason == "Completed" and .state.terminated.exitCode == 0) and
  (.spec.containers | length == 2) and
  any(.spec.containers[]; .name == "nginx" and .image == "nginx" and
      mount("/usr/share/nginx/html") and any(.ports[]?; .containerPort == 80)) and
  any(.spec.containers[]; .name == "monitor" and .image == "busybox" and mount("/data"))
' <<< "$pod" >/dev/null
[[ $(kubectl logs -n multi-lab full-pattern -c config-init) == 'Configuration written' ]]
[[ $(kubectl exec -n multi-lab full-pattern -c monitor -- cat /data/index.html) == 'Welcome to CKAD!' ]]
[[ $(kubectl exec -n multi-lab full-pattern -c monitor -- wget -qO- http://127.0.0.1/) == 'Welcome to CKAD!' ]]
logs=$(kubectl logs -n multi-lab full-pattern -c monitor)
[[ $(grep -Fxc 'Welcome to CKAD!' <<< "$logs") -ge 2 ]]
echo "PASS"

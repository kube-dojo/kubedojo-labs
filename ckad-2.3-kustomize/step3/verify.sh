#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
check_live() {
  local name="$1-web-app" ns=$2 image=$3 count=$4 debug=$5 deployment config
  deployment=$(kubectl get deployment "$name" -n "$ns" -o json)
  jq -e --arg image "$image" --argjson count "$count" '
    .spec.selector.matchLabels == {"app":"web"} and
    .spec.template.metadata.labels.app == "web" and
    .spec.template.spec.containers[0].image == $image and
    .spec.replicas == $count and .metadata.generation == .status.observedGeneration and
    .status.updatedReplicas == $count and .status.replicas == $count and
    .status.readyReplicas == $count and .status.availableReplicas == $count
  ' <<< "$deployment" >/dev/null
  config=$(jq -er '.spec.template.spec.containers[0].envFrom[0].configMapRef.name' <<< "$deployment")
  [[ $config =~ ^$1-app-config-[a-z0-9]{10}$ ]]
  kubectl get configmap "$config" -n "$ns" -o json | jq -e --arg ns "$ns" --arg debug "$debug" '
    .data == {"ENV":$ns,"DEBUG":$debug}
  ' >/dev/null
  kubectl get service "$name" -n "$ns" -o json | jq -e '
    .spec.selector == {"app":"web"} and .spec.ports[0].port == 80 and .spec.ports[0].targetPort == 80
  ' >/dev/null
  [[ $(kubectl exec -n "$ns" "deployment/$name" -- printenv ENV DEBUG) == "$ns"$'\n'"$debug" ]]
}
check_live dev development nginx:1.27-alpine 1 true
check_live prod production nginx:1.27 3 false
[[ $(cat "$USER_HOME/dev-deploy-name.txt") == dev-web-app ]]
echo "PASS"

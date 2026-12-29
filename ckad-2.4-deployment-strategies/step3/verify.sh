#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
check_deployment() {
  local deployment
  deployment=$(kubectl get deployment "$1" -n strategies -o json)
  jq -e --arg color "$1" --arg image "$2" '
    .spec.selector.matchLabels == {"app":"demo","version":$color} and
    .spec.template.metadata.labels.app == "demo" and .spec.template.metadata.labels.version == $color and
    (.spec.template.spec.containers | length == 1) and
    .spec.template.spec.containers[0].name == "nginx" and .spec.template.spec.containers[0].image == $image and
    .metadata.generation == .status.observedGeneration and .spec.replicas == 3 and
    .status.updatedReplicas == 3 and .status.replicas == 3 and
    .status.readyReplicas == 3 and .status.availableReplicas == 3
  ' <<< "$deployment" >/dev/null
}
check_deployment blue nginx:1.25
check_deployment green nginx:1.26
kubectl get service demo-svc -n strategies -o json | jq -e '
  .spec.selector == {"app":"demo","version":"green"} and
  .spec.ports[0].port == 80 and .spec.ports[0].targetPort == 80
' >/dev/null
[[ $(cat "$USER_HOME/active-version.txt") == green ]]
pods=$(kubectl get pods -n strategies -l app=demo,version=green -o json | jq -ce '
  [ .items[] | select(any(.status.conditions[]?; .type == "Ready" and .status == "True")) |
    .metadata.uid ] | sort | select(length == 3)
')
kubectl get endpointslices -n strategies -l kubernetes.io/service-name=demo-svc -o json |
  jq -e --argjson pods "$pods" '
    [ .items[].endpoints[] | select(.conditions.ready) |
      .targetRef.uid ] | sort == $pods
  ' >/dev/null
echo "PASS"

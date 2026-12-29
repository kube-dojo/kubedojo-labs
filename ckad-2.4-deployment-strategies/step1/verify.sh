#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
deployment=$(kubectl get deployment rolling-demo -n strategies -o json)
jq -e --arg image 'nginx:1.26' '
  .metadata.annotations["deployment.kubernetes.io/revision"] == "2" and
  .spec.paused != true and .spec.replicas == 4 and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].name == "nginx" and
  .spec.template.spec.containers[0].image == $image and
  .metadata.generation == .status.observedGeneration and
  .status.replicas == 4 and .status.updatedReplicas == 4 and
  .status.readyReplicas == 4 and .status.availableReplicas == 4 and
  .spec.minReadySeconds == 5 and .spec.strategy.type == "RollingUpdate" and
  .spec.strategy.rollingUpdate.maxSurge == 1 and .spec.strategy.rollingUpdate.maxUnavailable == 0 and
  .spec.template.spec.containers[0].readinessProbe.httpGet.path == "/" and
  .spec.template.spec.containers[0].readinessProbe.httpGet.port == 80 and
  .spec.selector.matchLabels == {"app":"rolling"} and .spec.template.metadata.labels.app == "rolling"
' <<< "$deployment" >/dev/null

uid=$(jq -er '.metadata.uid' <<< "$deployment")
kubectl get replicasets -n strategies -o json | jq -e --arg uid "$uid" '
  [ .items[] | select(any(.metadata.ownerReferences[]?; .controller and .uid == $uid)) |
    [.metadata.annotations["deployment.kubernetes.io/revision"],
     .spec.template.spec.containers[0].image, .spec.replicas] ] | sort ==
  [["1","nginx:1.25",0],["2","nginx:1.26",4]]
' >/dev/null
[[ $(cat "$USER_HOME/strategy-type.txt") == RollingUpdate ]]
echo "PASS"

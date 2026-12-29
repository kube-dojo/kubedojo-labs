#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
deployment=$(kubectl get deployment drill2 -n strategies -o json)
jq -e --arg image 'nginx:1.26' '
  .metadata.annotations["deployment.kubernetes.io/revision"] == "2" and
  .spec.paused != true and .spec.replicas == 3 and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].name == "nginx" and
  .spec.template.spec.containers[0].image == $image and
  .metadata.generation == .status.observedGeneration and
  .status.replicas == 3 and .status.updatedReplicas == 3 and
  .status.readyReplicas == 3 and .status.availableReplicas == 3 and
  .spec.strategy.type == "Recreate" and .spec.strategy.rollingUpdate == null and
  .spec.selector.matchLabels == {"app":"drill2"} and .spec.template.metadata.labels.app == "drill2"
' <<< "$deployment" >/dev/null

uid=$(jq -er '.metadata.uid' <<< "$deployment")
kubectl get replicasets -n strategies -o json | jq -e --arg uid "$uid" '
  [ .items[] | select(any(.metadata.ownerReferences[]?; .controller and .uid == $uid)) |
    [.metadata.annotations["deployment.kubernetes.io/revision"],
     .spec.template.spec.containers[0].image, .spec.replicas] ] | sort ==
  [["1","nginx:1.25",0],["2","nginx:1.26",3]]
' >/dev/null
kubectl get service drill2 -n strategies -o json | jq -e '
  .spec.selector == {"app":"drill2"} and .spec.ports[0].port == 80 and .spec.ports[0].targetPort == 80
' >/dev/null
[[ $(cat "$USER_HOME/recreate-strategy.txt") == Recreate ]]
echo "PASS"

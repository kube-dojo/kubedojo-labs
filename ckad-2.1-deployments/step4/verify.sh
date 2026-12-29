#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
deployment=$(kubectl get deployment broken-deploy -n ckad-deployments -o json)
jq -e --arg image 'nginx:1.30.9-alpine' '
  .metadata.annotations["deployment.kubernetes.io/revision"] == "2" and
  .spec.paused != true and .spec.replicas == 3 and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].name == "nginx" and
  .spec.template.spec.containers[0].image == $image and
  .metadata.generation == .status.observedGeneration and
  .status.replicas == 3 and .status.updatedReplicas == 3 and
  .status.readyReplicas == 3 and .status.availableReplicas == 3
' <<< "$deployment" >/dev/null

uid=$(jq -er '.metadata.uid' <<< "$deployment")
kubectl get replicasets -n ckad-deployments -o json | jq -e --arg uid "$uid" '
  [ .items[] | select(any(.metadata.ownerReferences[]?; .controller and .uid == $uid)) |
    [.metadata.annotations["deployment.kubernetes.io/revision"],
     .spec.template.spec.containers[0].image, .spec.replicas] ] | sort ==
  [["1","nginx:nonexistent",0],["2","nginx:1.30.9-alpine",3]]
' >/dev/null
[[ $(cat "$USER_HOME/fixed-replicas.txt") == 3 ]]
echo "PASS"

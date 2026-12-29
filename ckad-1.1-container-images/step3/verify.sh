#!/bin/bash
set -euo pipefail
deployment=$(kubectl get deployment broken-app -n images-lab -o json)
jq -e --arg image 'nginx:alpine' '
  .metadata.annotations["deployment.kubernetes.io/revision"] == "2" and
  .spec.paused != true and .spec.replicas == 1 and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].name == "nginx" and
  .spec.template.spec.containers[0].image == $image and
  .metadata.generation == .status.observedGeneration and
  .status.replicas == 1 and .status.updatedReplicas == 1 and
  .status.readyReplicas == 1 and .status.availableReplicas == 1
' <<< "$deployment" >/dev/null

uid=$(jq -er '.metadata.uid' <<< "$deployment")
kubectl get replicasets -n images-lab -o json | jq -e --arg uid "$uid" '
  [ .items[] | select(any(.metadata.ownerReferences[]?; .controller and .uid == $uid)) |
    [.metadata.annotations["deployment.kubernetes.io/revision"],
     .spec.template.spec.containers[0].image, .spec.replicas] ] | sort ==
  [["1","nginx:nonexistent",0],["2","nginx:alpine",1]]
' >/dev/null

echo "PASS"

#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
deployment=$(kubectl get deployment webapp -n ckad-deployments -o json)
jq -e --arg image 'nginx:1.31.11' '
  .metadata.annotations["deployment.kubernetes.io/revision"] == "3" and
  .spec.paused != true and .spec.replicas == 5 and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].name == "nginx" and
  .spec.template.spec.containers[0].image == $image and
  .metadata.generation == .status.observedGeneration and
  .status.replicas == 5 and .status.updatedReplicas == 5 and
  .status.readyReplicas == 5 and .status.availableReplicas == 5 and
  .spec.selector.matchLabels == {"app":"webapp"} and .spec.template.metadata.labels.app == "webapp"
' <<< "$deployment" >/dev/null

uid=$(jq -er '.metadata.uid' <<< "$deployment")
kubectl get replicasets -n ckad-deployments -o json | jq -e --arg uid "$uid" '
  [ .items[] | select(any(.metadata.ownerReferences[]?; .controller and .uid == $uid)) |
    [.metadata.annotations["deployment.kubernetes.io/revision"],
     .spec.template.spec.containers[0].image, .spec.replicas] ] | sort ==
  [["1","nginx:1.30.9-alpine",0],["2","nginx:1.31.11-alpine",0],["3","nginx:1.31.11",5]]
' >/dev/null
test -s "$USER_HOME/rollout-status.txt"
kubectl rollout status deployment/webapp -n ckad-deployments --watch=false | cmp - "$USER_HOME/rollout-status.txt"
echo "PASS"

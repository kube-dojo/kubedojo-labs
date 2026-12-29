#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
kubectl get pods -n images-lab -o json | jq -e '
  def ready($name; $policy):
    .metadata.name == $name and .status.phase == "Running" and
    any(.status.conditions[]?; .type == "Ready" and .status == "True") and
    (.spec.containers | length == 1) and .spec.containers[0].name == "nginx" and
    .spec.containers[0].image == "nginx:alpine" and .spec.containers[0].imagePullPolicy == $policy;
  any(.items[]; ready("pull-always"; "Always")) and
  any(.items[]; ready("pull-ifnotpresent"; "IfNotPresent"))
' >/dev/null
[[ $(cat "$USER_HOME/pull-policy.txt") == Always ]]
echo "PASS"

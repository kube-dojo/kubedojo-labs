#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
broken=$(kubectl get job broken-job -n jobs-lab --ignore-not-found -o name)
[[ -z $broken ]]
[[ $(cat "$USER_HOME/broken-job.log") == 'Backup failed: missing input' ]]
kubectl get job fixed-job -n jobs-lab -o json | jq -e --arg command 'echo Success; exit 0' '
  any(.status.conditions[]?; .type == "Complete" and .status == "True") and
  .spec.template.spec.restartPolicy == "Never" and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].image == "busybox:1.36" and
  .spec.template.spec.containers[0].command == ["sh", "-c", $command] and
  .spec.template.spec.containers[0].name == "worker" and
  .spec.backoffLimit == 2 and .status.succeeded == 1
' >/dev/null
[[ $(kubectl logs job/fixed-job -n jobs-lab) == Success ]]
echo "PASS"

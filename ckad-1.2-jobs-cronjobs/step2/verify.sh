#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
job=$(kubectl get job parallel-process -n jobs-lab -o json)
jq -e --arg command 'echo Processing item $JOB_COMPLETION_INDEX && sleep 3' '
  any(.status.conditions[]?; .type == "Complete" and .status == "True") and
  .spec.template.spec.restartPolicy == "Never" and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].image == "busybox:1.36" and
  .spec.template.spec.containers[0].command == ["sh", "-c", $command] and
  .spec.template.spec.containers[0].name == "worker" and
  .spec.completionMode == "Indexed" and .spec.parallelism == 2 and
  .spec.completions == 6 and .status.succeeded == 6 and .status.completedIndexes == "0-5"
' <<< "$job" >/dev/null
[[ $(cat "$USER_HOME/parallel-count.txt") == 6 ]]
echo "PASS"

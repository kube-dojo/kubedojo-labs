#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
job=$(kubectl get job db-backup -n jobs-lab -o json)
jq -e --arg command "echo 'Backing up database' && sleep 5 && echo 'Backup complete'" '
  any(.status.conditions[]?; .type == "Complete" and .status == "True") and
  .spec.template.spec.restartPolicy == "Never" and
  (.spec.template.spec.containers | length == 1) and
  .spec.template.spec.containers[0].image == "busybox:1.36" and
  .spec.template.spec.containers[0].command == ["sh", "-c", $command] and
  .spec.completions == 1 and .spec.parallelism == 1 and .status.succeeded == 1
' <<< "$job" >/dev/null
logs=$(kubectl logs job/db-backup -n jobs-lab)
[[ $logs == $'Backing up database\nBackup complete' ]]
printf '%s\n' "$logs" | cmp - "$USER_HOME/backup-logs.txt"
echo "PASS"

#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
cron=$(kubectl get cronjob hourly-cleanup -n jobs-lab -o json)
jq -e '
  .spec.schedule == "0 * * * *" and .spec.successfulJobsHistoryLimit == 3 and
  .spec.suspend != true and
  (.spec.jobTemplate.spec.template.spec.containers | length == 1) and
  .spec.jobTemplate.spec.template.spec.containers[0].image == "busybox:1.36" and
  .spec.jobTemplate.spec.template.spec.containers[0].command == ["sh", "-c", "echo \"Cleanup at $(date)\""]
' <<< "$cron" >/dev/null
[[ $(cat "$USER_HOME/cron-schedule.txt") == '0 * * * *' ]]
kubectl get job manual-cleanup -n jobs-lab -o json | jq -e --argjson cron "$cron" '
  .metadata.annotations["cronjob.kubernetes.io/instantiate"] == "manual" and
  any(.metadata.ownerReferences[]?; .kind == "CronJob" and .name == "hourly-cleanup" and
      .controller and .uid == $cron.metadata.uid) and
  .spec.template.spec.containers == $cron.spec.jobTemplate.spec.template.spec.containers and
  .status.succeeded == 1 and
  any(.status.conditions[]?; .type == "Complete" and .status == "True")
' >/dev/null
logs=$(kubectl logs job/manual-cleanup -n jobs-lab)
[[ $logs == 'Cleanup at '* ]]
date -d "${logs#Cleanup at }" >/dev/null
echo "PASS"

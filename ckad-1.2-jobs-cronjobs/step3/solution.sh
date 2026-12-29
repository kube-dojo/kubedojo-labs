#!/bin/bash
set -euo pipefail
# Keep the date substitution in the container command.
# shellcheck disable=SC2016
kubectl create cronjob hourly-cleanup -n jobs-lab --image=busybox:1.36 \
  --schedule='0 * * * *' -- sh -c 'echo "Cleanup at $(date)"'
kubectl get cronjob hourly-cleanup -n jobs-lab -o jsonpath='{.spec.schedule}' > "$HOME/cron-schedule.txt"
kubectl create job manual-cleanup --from=cronjob/hourly-cleanup -n jobs-lab
kubectl wait --for=condition=Complete job/manual-cleanup -n jobs-lab --timeout=60s
kubectl logs job/manual-cleanup -n jobs-lab
kubectl get job manual-cleanup -n jobs-lab -o jsonpath='{.metadata.ownerReferences[0].name}{"\n"}'

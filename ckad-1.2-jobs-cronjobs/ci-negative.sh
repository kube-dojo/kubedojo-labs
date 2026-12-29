#!/bin/bash
set -euo pipefail

# Reject false passes with untouched state or names alone, and reject crashes.
# The residual runner executes solutions after setup. Exercise the negative
# cases first, in its disposable cluster and a separate home for fixture files.
reject_all() {
  local scenario=$1 check status
  for check in /scenario/step*/verify.sh; do
    status=0
    bash -e "$check" || status=$?
    if [[ $status != 1 ]]; then
      echo "$scenario: $check returned $status, expected 1" >&2
      exit 1
    fi
    echo "$scenario: $check rejected (exit 1)"
  done
}

HOME=$(mktemp -d)
export HOME
reject_all untouched

for name in db-backup parallel-process manual-cleanup fixed-job; do
  kubectl create job "$name" -n jobs-lab --image=busybox:1.36 -- true
done
# shellcheck disable=SC2016
kubectl create cronjob hourly-cleanup -n jobs-lab --image=busybox:1.36 --schedule='0 * * * *' \
  -- sh -c 'echo "Cleanup at $(date)"'
kubectl wait -n jobs-lab --for=condition=Complete job/db-backup job/parallel-process job/manual-cleanup job/fixed-job --timeout=90s
printf 'Backup complete\n' > "$HOME/backup-logs.txt"
printf 6 > "$HOME/parallel-count.txt"
printf '0 * * * *' > "$HOME/cron-schedule.txt"
printf 'Backup failed: missing input\n' > "$HOME/broken-job.log"
reject_all name-only
kubectl delete job db-backup parallel-process manual-cleanup fixed-job -n jobs-lab
kubectl delete cronjob hourly-cleanup -n jobs-lab

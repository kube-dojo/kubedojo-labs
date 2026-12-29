#!/bin/bash
set -euo pipefail
kubectl create job db-backup --image=busybox:1.36 -n jobs-lab -- \
  sh -c "echo 'Backing up database' && sleep 5 && echo 'Backup complete'"
kubectl wait --for=condition=Complete job/db-backup -n jobs-lab --timeout=60s
kubectl logs job/db-backup -n jobs-lab > "$HOME/backup-logs.txt"

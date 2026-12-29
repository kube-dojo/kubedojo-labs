#!/bin/bash
set -euo pipefail
kubectl wait --for=condition=Failed job/broken-job -n jobs-lab --timeout=90s
kubectl get pods -l batch.kubernetes.io/job-name=broken-job -n jobs-lab
kubectl logs job/broken-job -n jobs-lab > "$HOME/broken-job.log"
kubectl delete job broken-job -n jobs-lab
cat <<'YAML' | kubectl create -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: fixed-job
  namespace: jobs-lab
spec:
  backoffLimit: 2
  template:
    spec:
      containers:
      - name: worker
        image: busybox:1.36
        command: ["sh", "-c", "echo Success; exit 0"]
      restartPolicy: Never
YAML
kubectl wait --for=condition=Complete job/fixed-job -n jobs-lab --timeout=60s
kubectl logs job/fixed-job -n jobs-lab

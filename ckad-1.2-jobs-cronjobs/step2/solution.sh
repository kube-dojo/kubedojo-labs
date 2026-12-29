#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl create -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: parallel-process
  namespace: jobs-lab
spec:
  completions: 6
  parallelism: 2
  completionMode: Indexed
  template:
    spec:
      containers:
      - name: worker
        image: busybox:1.36
        command: ["sh", "-c", "echo Processing item $JOB_COMPLETION_INDEX && sleep 3"]
      restartPolicy: Never
YAML
kubectl wait --for=condition=Complete job/parallel-process -n jobs-lab --timeout=90s
kubectl get job parallel-process -n jobs-lab -o jsonpath='{.status.completedIndexes}{"\n"}'
kubectl get job parallel-process -n jobs-lab -o jsonpath='{.status.succeeded}' > "$HOME/parallel-count.txt"

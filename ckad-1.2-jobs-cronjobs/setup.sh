#!/bin/bash
set -euo pipefail
echo "Waiting for Kubernetes cluster to be ready..."
if ! kubectl wait --for=condition=Ready node --all --timeout=90s; then
  echo "Lab setup stopped because the Kubernetes nodes did not become Ready." >&2
  exit 1
fi

_seed_k_bashrc() {
  local home line
  for home in /root /home/ubuntu; do
    [ -d "$home" ] || continue
    touch "$home/.bashrc"
    for line in "$@"; do
      grep -qxF "$line" "$home/.bashrc" 2>/dev/null || echo "$line" >> "$home/.bashrc"
    done
  done
}
_seed_k_bashrc \
  'alias k=kubectl' \
  'complete -o default -F __start_kubectl k'

kubectl create namespace jobs-lab --dry-run=client -o yaml | kubectl apply -f -

cat <<'YAML' | kubectl apply -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: broken-job
  namespace: jobs-lab
spec:
  backoffLimit: 2
  template:
    spec:
      containers:
      - name: worker
        image: busybox:1.36
        command: ["sh", "-c", "echo 'Backup failed: missing input' >&2; exit 1"]
      restartPolicy: Never
YAML

# The repository's kind runner copies the scenario and its driver to these paths.
if [[ ${BASH_SOURCE[0]:-} == /scenario/setup.sh && -f /opt/harness/run-steps.py ]]; then
  bash /scenario/ci-negative.sh
fi

echo "Cluster is ready!"

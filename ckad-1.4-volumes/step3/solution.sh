#!/bin/bash
set -euo pipefail
uid=$(kubectl get pod report-stack -n volumes-lab -o jsonpath='{.metadata.uid}')
# Pass the UID to the container as its first positional argument.
# shellcheck disable=SC2016
kubectl exec -n volumes-lab report-stack -c web -- sh -c '
  echo "$1" > /usr/share/nginx/html/sentinel.txt &&
  echo "$1" > /audit/sentinel.txt' sh "$uid"
kubectl delete pod report-stack -n volumes-lab --wait=true
kubectl apply -f "$HOME/report-stack.yaml"
kubectl wait -n volumes-lab --for=condition=Ready pod/report-stack --timeout=90s
kubectl exec -n volumes-lab report-stack -c web -- test ! -e /usr/share/nginx/html/sentinel.txt
kubectl exec -n volumes-lab report-stack -c web -- grep -Fxq "$uid" /audit/sentinel.txt
kubectl exec -n volumes-lab report-stack -c web -- cat /audit/runs.log > "$HOME/persistent-output.txt"

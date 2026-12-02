#!/bin/bash
set -euo pipefail
kubectl --request-timeout=10s -n sa-lab create serviceaccount dojo-reader
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: sa-reader
spec:
  serviceAccountName: dojo-reader
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/sa-reader --timeout=80s
kubectl --request-timeout=10s -n sa-lab get pod sa-reader -o jsonpath='{.spec.serviceAccountName}{"\n"}{range .spec.volumes[*]}{.name}{" "}{.projected.sources[0].serviceAccountToken.expirationSeconds}{" "}{.projected.sources[1].configMap.name}{" "}{.projected.sources[2].downwardAPI.items[0].fieldRef.fieldPath}{"\n"}{end}{.spec.containers[0].volumeMounts[0].mountPath}{"\n"}'
kubectl --request-timeout=10s -n sa-lab get serviceaccounts

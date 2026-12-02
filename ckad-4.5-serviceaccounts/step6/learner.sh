#!/bin/bash
# expect-exit: 0
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: dojo-no-api
spec:
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML

# expect-exit: 0
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s

# expect-exit: 0
# expect-output: \Asa=default automount=false volumes=\n\Z
kubectl --request-timeout=10s -n sa-lab get pod dojo-no-api -o jsonpath='sa={.spec.serviceAccountName} automount={.spec.automountServiceAccountToken} volumes={.spec.volumes}{"\n"}'

# expect-exit: 0
# expect-output: \Ano ServiceAccount token file\n\Z
kubectl --request-timeout=25s -n sa-lab exec dojo-no-api -- timeout 20 sh -ec '
  if [ -e /var/run/secrets/kubernetes.io/serviceaccount/token ] ||
     [ -L /var/run/secrets/kubernetes.io/serviceaccount/token ]; then
    echo "A ServiceAccount token file exists." >&2
    exit 1
  fi
  echo "no ServiceAccount token file"
'

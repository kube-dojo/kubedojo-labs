#!/bin/bash
# expect-exit: 0
kubectl --request-timeout=10s -n sa-lab create serviceaccount dojo-reader

# expect-exit: 0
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

# expect-exit: 0
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/sa-reader --timeout=80s

# expect-exit: 0
# expect-output: ^dojo-reader$
# expect-output: ^kube-api-access-[a-z0-9]{5} 3607 kube-root-ca\.crt metadata\.namespace$
# expect-output: ^/var/run/secrets/kubernetes\.io/serviceaccount$
kubectl --request-timeout=10s -n sa-lab get pod sa-reader -o jsonpath='{.spec.serviceAccountName}{"\n"}{range .spec.volumes[*]}{.name}{" "}{.projected.sources[0].serviceAccountToken.expirationSeconds}{" "}{.projected.sources[1].configMap.name}{" "}{.projected.sources[2].downwardAPI.items[0].fieldRef.fieldPath}{"\n"}{end}{.spec.containers[0].volumeMounts[0].mountPath}{"\n"}'

# expect-exit: 0
# expect-output: ^NAME\s+AGE$
# expect-output: ^default\s+\S+$
# expect-output: ^dojo-reader\s+\S+$
kubectl --request-timeout=10s -n sa-lab get serviceaccounts

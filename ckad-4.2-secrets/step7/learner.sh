#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "secret-broken" deleted( from secret-lab namespace)?$
# expect-output: ^pod/secret-broken created$
# expect-output: ^pod/secret-broken condition met$
# expect-output: ^MISSING_VALUE is set \(27 characters\)$
# shellcheck disable=SC2016 # The container shell expands MISSING_VALUE.
kd-sec delete pod secret-broken --ignore-not-found --wait=true --timeout=60s &&
  kd-sec apply -f - <<'EOF' &&
apiVersion: v1
kind: Pod
metadata:
  name: secret-broken
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    env:
    - name: MISSING_VALUE
      valueFrom:
        secretKeyRef:
          name: app-secret
          key: db-password
EOF
  kd-sec wait --for=condition=Ready pod/secret-broken --timeout=90s &&
  kd-sec exec secret-broken -- sh -c '[ -n "$MISSING_VALUE" ] && echo "MISSING_VALUE is set (${#MISSING_VALUE} characters)"'

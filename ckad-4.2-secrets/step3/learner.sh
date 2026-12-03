#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/secret-env created$
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-env
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    env:
    - name: API_KEY
      valueFrom:
        secretKeyRef:
          name: app-secret
          key: api-key
    envFrom:
    - prefix: APP_
      secretRef:
        name: app-secret
EOF

# expect-exit: 0
# expect-output: ^pod/secret-env condition met$
kd-sec wait --for=condition=Ready pod/secret-env --timeout=90s

# expect-exit: 0
# expect-output: \AAPI_KEY\nAPP_api-key\nAPP_db-password\n\Z
kd-sec exec secret-env -- sh -c 'env | cut -d= -f1 | grep -E "^(API_KEY|APP_)" | sort'

# expect-exit: 0
# expect-output: \AAPI_KEY matches \(23 characters\)\n\Z
# shellcheck disable=SC2016 # The container shell expands API_KEY.
kd-sec exec secret-env -- sh -c '[ "$API_KEY" = lab-api-key-placeholder ] && echo "API_KEY matches (${#API_KEY} characters)"'

# expect-exit: 0
# expect-output: \AAPP_db-password is set\n\Z
kd-sec exec secret-env -- sh -c 'printenv APP_db-password >/dev/null && echo "APP_db-password is set"'

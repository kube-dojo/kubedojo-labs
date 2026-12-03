#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/secret-projected created$
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-projected
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: db
      mountPath: /config
      readOnly: true
  volumes:
  - name: db
    secret:
      secretName: app-secret
      defaultMode: 0400
      items:
      - key: db-password
        path: db-password
EOF

# expect-exit: 0
# expect-output: ^pod/secret-projected condition met$
kd-sec wait --for=condition=Ready pod/secret-projected --timeout=90s

# expect-exit: 0
# expect-output: \Adb-password\n\Z
kd-sec exec secret-projected -- ls /config

# expect-exit: 0
# expect-output: \Ano api-key file\n\Z
kd-sec exec secret-projected -- sh -c '[ -e /config/api-key ] && echo "api-key present" || echo "no api-key file"'

# expect-exit: 0
# expect-output: \A400 /config/db-password\n\Z
kd-sec exec secret-projected -- stat -L -c '%a %n' /config/db-password

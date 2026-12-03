#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/secret-vol created$
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-vol
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: secrets
      mountPath: /secrets
      readOnly: true
  volumes:
  - name: secrets
    secret:
      secretName: app-secret
      defaultMode: 0400
EOF

# expect-exit: 0
# expect-output: ^pod/secret-vol condition met$
kd-sec wait --for=condition=Ready pod/secret-vol --timeout=90s

# expect-exit: 0
# expect-output: ^lrwxrwxrwx .* api-key -> \.\.data/api-key$
# expect-output: ^lrwxrwxrwx .* db-password -> \.\.data/db-password$
# expect-output: ^lrwxrwxrwx .* \.\.data -> \.\.[0-9]{4}_
kd-sec exec secret-vol -- ls -la /secrets

# expect-exit: 0
# expect-output: \A400 root /secrets/\.\.data/api-key\n400 root /secrets/\.\.data/db-password\n\Z
kd-sec exec secret-vol -- stat -c '%a %U %n' /secrets/..data/api-key /secrets/..data/db-password

# expect-exit: 0
# expect-output: \A\S+ /secrets tmpfs ro[, ]
kd-sec exec secret-vol -- grep ' /secrets ' /proc/mounts

# expect-exit: 0
# expect-output: \Aapi-key file matches\n\Z
# shellcheck disable=SC2016 # The container shell runs the substitution.
kd-sec exec secret-vol -- sh -c '[ "$(cat /secrets/api-key)" = lab-api-key-placeholder ] && echo "api-key file matches"'

# expect-exit: 0
# expect-output: ^Failed as expected: .*Read-only file system
kd-must-fail 'Read-only file system' kd-sec exec secret-vol -- sh -c 'echo changed >/secrets/api-key'

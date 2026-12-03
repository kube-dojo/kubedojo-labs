# Project one key to a chosen path

Create a Pod that exposes only `db-password`, as the file `/config/db-password`. Predict what `ls /config` prints and whether `api-key` is reachable through this volume.

```bash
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
kd-sec wait --for=condition=Ready pod/secret-projected --timeout=90s
kd-sec exec secret-projected -- ls /config
kd-sec exec secret-projected -- sh -c '[ -e /config/api-key ] && echo "api-key present" || echo "no api-key file"'
kd-sec exec secret-projected -- stat -L -c '%a %n' /config/db-password
```

Expect `pod/secret-projected created` and `pod/secret-projected condition met`. `ls /config` prints only `db-password` (plain `ls` hides the `..data` entries), the second command prints `no api-key file`, and `stat -L` follows the symlink and prints `400 /config/db-password`.

The check reads the stored `items`, lists the projected data directory inside the container, compares the file with the `db-password` value it decodes from `app-secret`, and reads the file's mode.

Explain how `items` both selects and names the projected file.

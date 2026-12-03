# Consume keys as environment variables

Create a Pod that maps `api-key` to `API_KEY` with `secretKeyRef` and imports the whole Secret with `envFrom` under the prefix `APP_`. Predict the names of the imported variables before you run the block. The checks read the process environment inside the container and print names and a comparison, not the values.

```bash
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
kd-sec wait --for=condition=Ready pod/secret-env --timeout=90s
kd-sec exec secret-env -- sh -c 'env | cut -d= -f1 | grep -E "^(API_KEY|APP_)" | sort'
kd-sec exec secret-env -- sh -c '[ "$API_KEY" = lab-api-key-placeholder ] && echo "API_KEY matches (${#API_KEY} characters)"'
kd-sec exec secret-env -- sh -c 'printenv APP_db-password >/dev/null && echo "APP_db-password is set"'
```

Expect `pod/secret-env created` and `pod/secret-env condition met`. The name list reads `API_KEY`, `APP_api-key` and `APP_db-password`: `envFrom` imported both keys with the prefix and kept the hyphens. The comparison prints `API_KEY matches (23 characters)`, and the last command prints `APP_db-password is set`. If any `exec` fails, `kubectl` reports the error and a nonzero exit code instead of a match line; read it before going on.

The wait is 90 seconds here, inside the lab's command time limit; the module allows 180. The check reads the stored references, then runs `printenv` in the container and compares each variable with the value it decodes from `app-secret` itself.

Kubernetes 1.34 and later import every key through `envFrom`, hyphens included. An older hosted cluster can skip `APP_api-key` and `APP_db-password` and record an `InvalidEnvironmentVariableNames` event instead.

Explain why `APP_db-password` exists although a shell cannot expand it, and how the block proved the value reached the container without printing it.

# Fix the environment reference by replacing the Pod

The field to correct is `env[].valueFrom.secretKeyRef.key`. Kubernetes does not allow that field to change on an existing Pod, so replace the Pod: delete it, wait until it is gone, and create it again with an existing key. The block is one chain that you can run again after an interruption: `--ignore-not-found` lets it continue when the old Pod is already gone, and any real failure stops the chain with a nonzero status.

```bash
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
```

Expect `pod "secret-broken" deleted from secret-lab namespace` once the old Pod is gone (`--wait=true` blocks until then; a `kubectl` client older than the module's prints `pod "secret-broken" deleted`; on a rerun after the Pod is already gone, the delete prints nothing and the chain continues), then `pod/secret-broken created`, `pod/secret-broken condition met`, and `MISSING_VALUE is set (27 characters)`. The lab's timeouts are shorter than the module's 120 and 180 seconds so that each command fits the lab's time limit.

Adding a `missing-key` key to the Secret would also have let the kubelet start the original container on its next retry, but that changes the data to fit a typo; correcting the reference is the fix the task asks for. The check therefore reads the stored reference and the Secret's keys, then compares `MISSING_VALUE`, read with `printenv` in the container, with the `db-password` value it decodes from `app-secret`.

Name the Pod field that needed correction and why the Pod had to be replaced. Leave `secret-broken-vol` as it is.

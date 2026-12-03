# Drill C: generate, review and apply a manifest

First remove Drill B's Pod, the delete that closes the module's Drill B. Then predict the `restartPolicy` the generated YAML contains.

```bash
kd-pod delete pod broken --timeout=60s
kd-pod run quick --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --labels=app=web,env=test --port=80 --env=MODE=drill \
  --dry-run=client -o yaml > "$HOME/quick.yaml"
grep -nE 'restartPolicy|containerPort|MODE' "$HOME/quick.yaml"
kd-pod apply -f "$HOME/quick.yaml"
kd-pod wait pod/quick --for=condition=Ready --timeout=90s
kd-pod get pod quick --show-labels
```

Expect `pod "broken" deleted from pod-lab namespace`. Nothing is created by the `run` command; `grep` prints the lines with `containerPort: 80`, `name: MODE` and `restartPolicy: Always`, the default of `kubectl run`. The apply prints `pod/quick created`, the wait prints `condition met`, and `get pod --show-labels` shows LABELS `app=web,env=test`. The module keeps the manifest in its run directory; this lab keeps it in your home directory.

The module's drill ends by deleting `quick` and its manifest. Here both stay, so the check can read them: it requires the manifest file, reads `quick`'s `Ready` condition, labels, port, environment variable and `restartPolicy`, requires the annotation `kubectl apply` records, and requires `kubectl diff` of the file against the live Pod to find no difference. The platform discards the cluster at the end.

Explain what you checked in the generated YAML before you applied it.

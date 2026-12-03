# Drill A: a crash loop

Three short drills reuse the evidence habits from the first five steps. Predict the exit code and what `--previous` shows.

```bash
kd-pod run failing --image=busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4 --command -- sh -c 'echo "config file missing"; exit 1'
kd-pod wait pod/failing --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'=1 --timeout=90s
kd-pod get pod failing
kd-pod logs failing --previous
```

Expect `pod/failing created`, then `condition met` once the container has exited with code `1` and been restarted at least once. `get pod` shows RESTARTS of at least `1` with the time since the last restart, and STATUS `Error`, `CrashLoopBackOff` or briefly `Running`, depending on where the back-off is. `logs --previous` prints `config file missing`, the output of the instance that exited; the exit code came from the Pod status. `kd-pod describe pod failing` would show the same in `Last State`.

The module's drill ends with `podlab delete pod failing`. Here that delete opens the next step, so the check can read the container status first: it requires `restartPolicy` `Always`, a `lastState` that terminated with exit code `1`, and at least one restart.

Prove the exit code from the Pod status before you read the previous logs.

# Delete the Pod and watch the grace period

Delete `webapp` without waiting, read the grace period the API server recorded, watch the Pod report `Terminating`, and time how long it takes to disappear. The `preStop` sleep must finish before nginx gets its stop signal, and then the sidecar stops last. Predict the shortest possible time.

```bash
start=$SECONDS &&
  kd-pod delete pod webapp --wait=false
kd-pod wait pod/webapp --for=jsonpath='{.metadata.deletionGracePeriodSeconds}'=20 --timeout=5s
kd-pod get pod webapp
kd-pod wait --for=delete pod/webapp --timeout=90s
elapsed=$((SECONDS - start)) &&
  if ((elapsed < 5)); then
    echo "UNEXPECTED: the pod was gone after ${elapsed}s, before the 5-second preStop sleep could finish." >&2
    false
  else
    echo "webapp was deleted after ${elapsed}s, inside its 20-second grace period."
  fi
```

Expect `pod "webapp" deleted from pod-lab namespace` right away, because `--wait=false` returns once the API server has recorded the deletion; then `condition met`, because the Pod still exists with `deletionGracePeriodSeconds` `20`. `get pod` shows STATUS `Terminating`. The `wait --for=delete` prints `pod/webapp condition met` once the kubelet has stopped every container and the object is gone, and the last line reports at least 5 seconds, usually well under 20: the `preStop` sleep held `web` for 5 seconds, nginx then received its image's stop signal, `SIGQUIT`, and shut down gracefully with no open connections, and the trapped sidecar exited as soon as it got its signal. Without the `trap`, the sidecar's shell would ignore the signal as process 1 of its container and be killed only at the end of the 20 seconds.

The check requires that `webapp` no longer exists. The timing is proved by the commands above: once the Pod is gone, no object records how long its shutdown took.

Explain what `--wait=false` changes and what it does not, and why the sidecar stopped after `web` and not before.

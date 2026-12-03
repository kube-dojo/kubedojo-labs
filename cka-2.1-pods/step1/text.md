# Create the Pod and prove the start order

Create `webapp`: a regular init container `init-setup` writes the page nginx will serve, a native sidecar `log-reader` follows nginx's access log, and the `web` container runs nginx with a readiness probe for a page that does not exist yet and a five-second `preStop` sleep inside a 20-second grace period. Two `emptyDir` volumes carry the page and the log. The sidecar's shell traps the stop signal so that it exits promptly at shutdown instead of waiting for `SIGKILL`. Predict the `READY` column before you run it.

```bash
kd-pod apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: webapp
  labels:
    app: webapp
spec:
  terminationGracePeriodSeconds: 20
  initContainers:
  - name: init-setup
    image: busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4
    command: ['sh', '-c', 'echo "Init complete" > /shared/index.html']
    volumeMounts:
    - name: shared
      mountPath: /shared
  - name: log-reader
    image: busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4
    restartPolicy: Always
    command: ['sh', '-c', 'trap "exit 0" TERM; tail -F /logs/access.log & wait']
    volumeMounts:
    - name: logs
      mountPath: /logs
  containers:
  - name: web
    image: nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
    ports:
    - containerPort: 80
    readinessProbe:
      httpGet:
        path: /ready.html
        port: 80
      periodSeconds: 2
    lifecycle:
      preStop:
        sleep:
          seconds: 5
    volumeMounts:
    - name: shared
      mountPath: /usr/share/nginx/html
    - name: logs
      mountPath: /var/log/nginx
  volumes:
  - name: shared
    emptyDir: {}
  - name: logs
    emptyDir: {}
EOF
kd-pod wait pod/webapp --for=jsonpath='{.status.containerStatuses[0].started}'=true --timeout=90s
kd-pod get pod webapp
kd-pod get pod webapp -o jsonpath='{range .status.initContainerStatuses[*]}init {.name}: exit={.state.terminated.exitCode} reason={.state.terminated.reason} running-since={.state.running.startedAt}{"\n"}{end}{range .status.containerStatuses[*]}app {.name}: started={.started} ready={.ready} restarts={.restartCount}{"\n"}{end}'
```

Expect `pod/webapp created`, then `pod/webapp condition met` once the `web` container has started (pulling both images can take a minute). `get pod` prints one row: `webapp` with READY `1/2`, STATUS `Running`, RESTARTS `0`. The `2` counts the sidecar and the web container. The `1` is the sidecar, which has no readiness probe and so is ready once it runs; `web` is not ready because `/ready.html` returns 404. The JSONPath lines read `init init-setup: exit=0 reason=Completed running-since=`, `init log-reader: exit= reason= running-since=<timestamp>` and `app web: started=true ready=false restarts=0`: the regular init container has terminated and the sidecar is still running. If the wait times out, run `kd-pod describe pod webapp` and read the Events: an image pull failure stops this task before anything else matters.

This lab did not verify the hosted backend's Kubernetes version or its access to Docker Hub. A release without native sidecars or without the `sleep` `preStop` action refuses this Pod or runs it differently from the module's kind 1.37 cluster.

Now prove the order from the timestamps the kubelet recorded, not from logs. The block reads when `init-setup` finished, when `log-reader` started and when `web` started, refuses if any is missing, and checks that each step began no earlier than the one before it. The timestamps have one-second resolution, so two of them can be equal.

```bash
init_done=$(kd-pod get pod webapp -o jsonpath='{.status.initContainerStatuses[?(@.name=="init-setup")].state.terminated.finishedAt}') &&
  sidecar_start=$(kd-pod get pod webapp -o jsonpath='{.status.initContainerStatuses[?(@.name=="log-reader")].state.running.startedAt}') &&
  web_start=$(kd-pod get pod webapp -o jsonpath='{.status.containerStatuses[?(@.name=="web")].state.running.startedAt}') &&
  if [[ -z $init_done || -z $sidecar_start || -z $web_start ]]; then
    echo "UNEXPECTED: a timestamp is missing (init done '$init_done', sidecar '$sidecar_start', web '$web_start')." >&2
    false
  elif [[ $sidecar_start < $init_done || $web_start < $sidecar_start ]]; then
    echo "UNEXPECTED: order init $init_done, sidecar $sidecar_start, web $web_start" >&2
    false
  else
    echo "Order proven: init-setup finished $init_done, log-reader started $sidecar_start, web started $web_start"
  fi
```

Expect one line that starts `Order proven:` with three UTC timestamps in non-decreasing order. The timestamps are RFC 3339 strings in one format, so comparing them as text compares them as times.

The check reads the same container states and timestamps, reads the page `init-setup` wrote from inside `web`, and reads the stored grace period, readiness probe, `preStop` hook and mounts.

Explain why READY says `1/2` and which container the `1` is, and why the sidecar could not have started before `init-setup` finished.

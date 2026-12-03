#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/webapp created$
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

# expect-exit: 0
# expect-output: ^pod/webapp condition met$
kd-pod wait pod/webapp --for=jsonpath='{.status.containerStatuses[0].started}'=true --timeout=90s

# expect-exit: 0
# expect-output: ^webapp\s+1/2\s+Running\s+0\s
kd-pod get pod webapp

# expect-exit: 0
# expect-output: ^init init-setup: exit=0 reason=Completed running-since=$
# expect-output: ^init log-reader: exit= reason= running-since=\d{4}-\d\d-\d\dT\S+Z$
# expect-output: ^app web: started=true ready=false restarts=0$
kd-pod get pod webapp -o jsonpath='{range .status.initContainerStatuses[*]}init {.name}: exit={.state.terminated.exitCode} reason={.state.terminated.reason} running-since={.state.running.startedAt}{"\n"}{end}{range .status.containerStatuses[*]}app {.name}: started={.started} ready={.ready} restarts={.restartCount}{"\n"}{end}'

# expect-exit: 0
# expect-output: ^Order proven: init-setup finished \S+Z, log-reader started \S+Z, web started \S+Z$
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

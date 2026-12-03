#!/bin/bash
set -euo pipefail
# log-reader runs as a regular container, so nothing orders it after init-setup.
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
  - name: log-reader
    image: busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4
    command: ['sh', '-c', 'trap "exit 0" TERM; tail -F /logs/access.log & wait']
    volumeMounts:
    - name: logs
      mountPath: /logs
  volumes:
  - name: shared
    emptyDir: {}
  - name: logs
    emptyDir: {}
EOF
# Both regular containers are listed in containerStatuses; wait until both have started.
started=
for _ in $(seq 90); do
  started=$(kd-pod get pod webapp -o 'jsonpath={.status.containerStatuses[*].started}')
  [[ $started == 'true true' ]] && break
  sleep 1
done
[[ $started == 'true true' ]]

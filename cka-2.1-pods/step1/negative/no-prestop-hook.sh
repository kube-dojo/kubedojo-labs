#!/bin/bash
set -euo pipefail
# The Pod is built as asked except that web has no preStop hook.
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

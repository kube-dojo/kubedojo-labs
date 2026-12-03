#!/bin/bash
set -euo pipefail
# The same failing command, but with --restart=Never: it exits 1 once and is never restarted.
kd-pod run failing --image=busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4 --restart=Never --command -- sh -c 'echo "config file missing"; exit 1'
kd-pod wait pod/failing --for=jsonpath='{.status.phase}'=Failed --timeout=90s

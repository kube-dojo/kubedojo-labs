#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/failing created$
kd-pod run failing --image=busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4 --command -- sh -c 'echo "config file missing"; exit 1'

# expect-exit: 0
# expect-output: ^pod/failing condition met$
kd-pod wait pod/failing --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'=1 --timeout=90s

# expect-exit: 0
# expect-output: ^failing\s+[01]/1\s+\S+\s+[1-9]
kd-pod get pod failing

# expect-exit: 0
# expect-output: \Aconfig file missing\n\Z
kd-pod logs failing --previous

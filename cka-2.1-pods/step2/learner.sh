#!/bin/bash
# expect-exit: 0
# expect-output: ^Ready=False ContainersNotReady$
# expect-output: ^ContainersReady=False ContainersNotReady$
# expect-output: ^Initialized=True $
kd-pod get pod webapp -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'

# expect-exit: 0
# expect-output: \ANot ready because of: containers with unready status: \[web\]\n\Z
msg=$(kd-pod get pod webapp -o jsonpath='{.status.conditions[?(@.type=="ContainersReady")].message}') &&
  if [[ $msg != 'containers with unready status: [web]' ]]; then
    echo "UNEXPECTED: ContainersReady message is '$msg'." >&2
    false
  else
    echo "Not ready because of: $msg"
  fi

# expect-exit: 0
# expect-output: \A\Z
kd-pod exec webapp -c web -- timeout 20 sh -c 'echo ok > /usr/share/nginx/html/ready.html'

# expect-exit: 0
# expect-output: ^pod/webapp condition met$
kd-pod wait pod/webapp --for=condition=Ready --timeout=60s

# expect-exit: 0
# expect-output: ^pod/webapp condition met$
kd-pod wait pod/webapp --for=jsonpath='{.status.containerStatuses[0].restartCount}'=0 --timeout=10s

# expect-exit: 0
# expect-output: ^webapp\s+2/2\s+Running\s+0\s
kd-pod get pod webapp

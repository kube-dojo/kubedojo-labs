#!/bin/bash
# expect-exit: 0
# expect-output: \AInit complete\n\Z
kd-pod exec webapp -c log-reader -- timeout 20 wget -qO- http://127.0.0.1/

# expect-exit: 0
# expect-output: \Awebapp IP: \S+\n\Z
ip=$(kd-pod get pod webapp -o jsonpath='{.status.podIP}') &&
  [[ -n $ip ]] &&
  echo "webapp IP: $ip"

# expect-exit: 0
# expect-output: ^pod/client created$
kd-pod run client --image=busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4 --restart=Never --command -- wget -qO- -T 10 "http://$ip/"

# expect-exit: 0
# expect-output: ^pod/client condition met$
kd-pod wait pod/client --for=jsonpath='{.status.phase}'=Succeeded --timeout=90s

# expect-exit: 0
# expect-output: \AInit complete\n\Z
kd-pod logs client

# expect-exit: 0
# expect-output: \Aaccess\.log is a regular file\n\Z
kd-pod exec webapp -c web -- timeout 20 sh -c 'test -f /var/log/nginx/access.log && ! test -L /var/log/nginx/access.log && echo "access.log is a regular file"'

# expect-exit: 0
# expect-output: \A2\n\Z
kd-pod exec webapp -c log-reader -- timeout 20 grep -c '"GET / HTTP/1.1" 200' /logs/access.log

# expect-exit: 0
# expect-output: ^pod "client" deleted
kd-pod delete pod client --timeout=60s

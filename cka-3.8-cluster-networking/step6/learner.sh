#!/bin/bash
# expect-exit: 0
# expect-output: ^PASS ok: http://trace-svc$
kd-http ok http://trace-svc

# expect-exit: 0
# expect-output: ^tcp\s+6\s+\d+\s+TIME_WAIT\s+src=10\.244\.\d+\.\d+\s+dst=10\.96\.\d+\.\d+\s+sport=\d+\s+dport=80\s+src=10\.244\.\d+\.\d+\s+dst=10\.244\.\d+\.\d+\s+sport=80\s+dport=\d+\s+\[ASSURED\]
# expect-output: flow entries have been shown\.$
if command -v conntrack >/dev/null; then sudo conntrack -L -p tcp -d "$SVC_IP"; else echo 'conntrack is not installed on this node; use the debug Pod below.'; fi

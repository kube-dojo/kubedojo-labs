#!/bin/bash
# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io "deny-trace-backend" deleted
kubectl -n trace-lab delete networkpolicy deny-trace-backend

# expect-exit: 0
# expect-output: ^PASS ok: http://trace-svc$
kd-wait-http ok http://trace-svc

# expect-exit: 0
# expect-output: ^PASS ok: http://10\.244\.\d+\.\d+$
kd-http ok "http://$EP_IP"

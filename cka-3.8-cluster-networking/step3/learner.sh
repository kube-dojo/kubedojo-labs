#!/bin/bash
# expect-exit: 0
# expect-output: ^PASS ok: http://trace-svc$
kd-http ok http://trace-svc

# expect-exit: 0
# expect-output: ^PASS ok: http://10\.244\.\d+\.\d+$
kd-http ok "http://${EP_IP:?run step 2 first}"

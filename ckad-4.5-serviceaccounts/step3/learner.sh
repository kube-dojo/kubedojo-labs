#!/bin/bash
# expect-exit: 0
# expect-output: ^HTTP 403$
# expect-output: "reason":\s*"Forbidden"
# expect-output: "code":\s*403\b
# expect-output: system:serviceaccount:sa-lab:dojo-reader
# expect-output: ^command terminated with exit code 22$
kd-sa-http forbidden

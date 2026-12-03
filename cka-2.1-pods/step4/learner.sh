#!/bin/bash
# expect-exit: 0
# expect-output: ^Failed as expected: The Pod "webapp" is invalid: spec: Forbidden: pod updates may not change fields other than
kd-must-fail 'spec: Forbidden: pod updates may not change fields other than' \
  kd-pod patch pod webapp --type=json -p '[{"op":"add","path":"/spec/containers/0/env","value":[{"name":"MODE","value":"debug"}]}]'

# expect-exit: 0
# expect-output: \AThe refused patch stored nothing\.\n\Z
if ! env=$(kd-pod get pod webapp -o jsonpath='{.spec.containers[0].env}'); then
  echo 'UNEXPECTED: reading the pod failed, so nothing is proven.' >&2
  false
elif [[ -n $env ]]; then
  echo "UNEXPECTED: env was stored: $env" >&2
  false
else
  echo 'The refused patch stored nothing.'
fi

# expect-exit: 0
# expect-output: ^pod/webapp labeled$
kd-pod label pod webapp tier=frontend

# expect-exit: 0
# expect-output: ^webapp\s+2/2\s+Running\s+0\s+\S+\s+frontend$
kd-pod get pod webapp -L tier

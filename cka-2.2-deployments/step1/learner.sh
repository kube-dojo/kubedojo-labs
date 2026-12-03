#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment.apps/webapp created$
kd-deploy create deployment webapp --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=3

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: ^webapp\s+3/3\s+3\s+3\s
available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $available == 3 ]] &&
  kd-deploy get deployment webapp

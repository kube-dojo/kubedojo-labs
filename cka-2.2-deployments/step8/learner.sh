#!/bin/bash
# expect-exit: 0
# expect-output: with revision #1$
# expect-output: ^\s+Image:\s+nginx:1\.30\.8@sha256:[0-9a-f]{64}$
kd-deploy rollout history deployment/webapp --revision=1

# expect-exit: 0
# expect-output: ^deployment.apps/webapp rolled back$
kd-deploy rollout undo deployment/webapp --to-revision=1

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: \ARevision 1 restored: the original image without WORKLOAD_MODE\.\n\Z
original=$(kd-deploy get deployment webapp -o \
  'jsonpath={.spec.template.spec.containers[0].image}{"|"}{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}') &&
  [[ $original == "nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9|" ]] &&
  echo 'Revision 1 restored: the original image without WORKLOAD_MODE.'

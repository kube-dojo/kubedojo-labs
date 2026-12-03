#!/bin/bash
# expect-exit: 0
# expect-output: \ABefore scaling: replicaset\.apps/webapp-[a-z0-9]+\n\Z
first_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ $first_rs == replicaset.apps/webapp-* && $first_rs != *$'\n'* ]] &&
  echo "Before scaling: $first_rs"

# expect-exit: 0
# expect-output: ^deployment.apps/webapp scaled$
kd-deploy scale deployment webapp --replicas=5

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: \Areplicaset\.apps/webapp-[a-z0-9]+ now has five available Pods\.\n\Z
current_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $current_rs == "$first_rs" && $available == 5 ]] &&
  printf '%s now has five available Pods.\n' "$current_rs"

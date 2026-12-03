#!/bin/bash
# expect-exit: 0
# expect-output: \AComparing against Deployment [0-9a-f-]{36} and replicaset\.apps/webapp-[a-z0-9]+\n\Z
deployment_uid=$(kd-deploy get deployment webapp -o jsonpath='{.metadata.uid}') &&
  first_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ -n $deployment_uid && $first_rs == replicaset.apps/webapp-* && $first_rs != *$'\n'* ]] &&
  echo "Comparing against Deployment $deployment_uid and $first_rs"

# expect-exit: 0
# expect-output: ^deployment.apps/webapp patched$
kd-deploy patch deployment webapp --type=strategic --patch \
  '{"metadata":{"annotations":{"kubernetes.io/change-cause":"Switch NGINX image"}},"spec":{"template":{"spec":{"containers":[{"name":"nginx","image":"nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e"}]}}}}'

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: ^webapp-[a-z0-9]+\s+[0-9a-f-]{36}\s+nginx:1\.31\.10@sha256:[0-9a-f]{64}\s+5\s+5$
# expect-output: ^webapp-[a-z0-9]+\s+[0-9a-f-]{36}\s+nginx:1\.30\.8@sha256:[0-9a-f]{64}\s+0\s+<none>$
rows=$(kd-deploy get rs -l app=webapp --no-headers -o \
  'custom-columns=NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].uid,IMAGE:.spec.template.spec.containers[0].image,DESIRED:.spec.replicas,AVAILABLE:.status.availableReplicas') &&
  printf '%s\n' "$rows" &&
  awk -v owner="$deployment_uid" -v old="${first_rs#*/}" -v image="nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e" '
    $2 == owner && $1 == old && $4 == "0" { old_scaled_down++ }
    $2 == owner && $1 != old && $3 == image && $4 == "5" && $5 == "5" { new_available++ }
    END { exit !(NR == 2 && old_scaled_down == 1 && new_available == 1) }
  ' <<<"$rows"

# expect-exit: 0
# expect-output: ^1\s+<none>$
# expect-output: ^2\s+Switch NGINX image$
kd-deploy rollout history deployment/webapp

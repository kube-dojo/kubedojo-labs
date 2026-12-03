#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment.apps/webapp patched$
kd-deploy patch deployment webapp --type=merge --patch '{"spec":{"progressDeadlineSeconds":600}}'

# expect-exit: 0
# expect-output: ^2\s+Switch NGINX image$
# expect-output: ^3\s+Intentionally unpullable image$
kd-deploy rollout history deployment/webapp

# expect-exit: 0
# expect-output: ^deployment.apps/webapp rolled back$
kd-deploy rollout undo deployment/webapp

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: \ARestored nginx:1\.31\.10@sha256:[0-9a-f]{64} with five available replicas\.\n\Z
restored=$(kd-deploy get deployment webapp -o jsonpath='{.spec.template.spec.containers[0].image}') &&
  available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $restored == "nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e" && $available == 5 ]] &&
  printf 'Restored %s with five available replicas.\n' "$restored"

# expect-exit: 0
# expect-output: ^3\s+Intentionally unpullable image$
# expect-output: ^4\s+Switch NGINX image$
kd-deploy rollout history deployment/webapp

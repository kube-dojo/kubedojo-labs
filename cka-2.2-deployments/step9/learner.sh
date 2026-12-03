#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment.apps "webapp" deleted
kd-deploy delete deployment webapp --wait=true --timeout=60s

# expect-exit: 0
# expect-output: ^deployment.apps/recreate-demo created$
manifest=$(kd-deploy create deployment recreate-demo --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 \
  --replicas=2 --dry-run=client -o yaml) &&
  kd-deploy apply -f - <<<"$manifest"

# expect-exit: 0
# expect-output: ^deployment "recreate-demo" successfully rolled out$
kd-deploy rollout status deployment/recreate-demo --timeout=90s

# expect-exit: 0
# expect-output: ^deployment.apps/recreate-demo patched$
kd-deploy patch deployment recreate-demo --type=merge --patch \
  '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'

# expect-exit: 0
# expect-output: ^deployment.apps/recreate-demo image updated$
kd-deploy set image deployment/recreate-demo "nginx=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e"

# expect-exit: 0
# expect-output: ^deployment "recreate-demo" successfully rolled out$
kd-deploy rollout status deployment/recreate-demo --timeout=90s

# expect-exit: 0
# expect-output: \Arecreate-demo runs nginx 1\.31\.10 with the Recreate strategy and two available replicas\.\n\Z
drill=$(kd-deploy get deployment recreate-demo -o \
  'jsonpath={.spec.strategy.type}{"|"}{.spec.template.spec.containers[0].image}{"|"}{.status.availableReplicas}') &&
  [[ $drill == "Recreate|nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e|2" ]] &&
  echo 'recreate-demo runs nginx 1.31.10 with the Recreate strategy and two available replicas.'

#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment.apps "recreate-demo" deleted
kd-deploy delete deployment recreate-demo --wait=true --timeout=60s

# expect-exit: 0
# expect-output: ^deployment.apps/scale-test created$
kd-deploy create deployment scale-test --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=2

# expect-exit: 0
# expect-output: ^deployment "scale-test" successfully rolled out$
kd-deploy rollout status deployment/scale-test --timeout=90s

# expect-exit: 0
# expect-output: ^deployment.apps/scale-test scaled$
kd-deploy scale deployment scale-test --replicas=0

# expect-exit: 0
# expect-output: ^deployment "scale-test" successfully rolled out$
kd-deploy rollout status deployment/scale-test --timeout=90s

# expect-exit: 0
# expect-output: \AThe ReplicaSet of scale-test is scaled to zero\.\n\Z
desired=$(kd-deploy get rs -l app=scale-test -o jsonpath='{.items[*].spec.replicas}') &&
  [[ $desired == 0 ]] &&
  echo 'The ReplicaSet of scale-test is scaled to zero.'

# expect-exit: 0
# expect-output: ^deployment.apps/scale-test scaled$
kd-deploy scale deployment scale-test --replicas=2

# expect-exit: 0
# expect-output: ^deployment "scale-test" successfully rolled out$
kd-deploy rollout status deployment/scale-test --timeout=90s

# expect-exit: 0
# expect-output: \Ascale-test has two available replicas again\.\n\Z
available=$(kd-deploy get deployment scale-test -o jsonpath='{.status.availableReplicas}') &&
  [[ $available == 2 ]] &&
  echo 'scale-test has two available replicas again.'

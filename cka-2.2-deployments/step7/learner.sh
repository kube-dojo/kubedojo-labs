#!/bin/bash
# expect-exit: 0
# expect-output: \A3 ReplicaSets before the pause\n\Z
before_pause=$(kd-deploy get rs -l app=webapp -o name) &&
  before_count=$(awk 'END {print NR}' <<<"$before_pause") &&
  echo "$before_count ReplicaSets before the pause"

# expect-exit: 0
# expect-output: ^deployment.apps/webapp paused$
kd-deploy rollout pause deployment/webapp

# expect-exit: 0
# expect-output: ^deployment.apps/webapp image updated$
kd-deploy set image deployment/webapp "nginx=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9"

# expect-exit: 0
# expect-output: ^deployment.apps/webapp env updated$
kd-deploy set env deployment/webapp WORKLOAD_MODE=practice

# expect-exit: 0
# expect-output: ^deployment.apps/webapp condition met$
# expect-output: ^No new ReplicaSet while paused\.$
generation=$(kd-deploy get deployment webapp -o jsonpath='{.metadata.generation}') &&
  [[ -n $generation ]] &&
  kd-deploy wait deployment/webapp --for="jsonpath={.status.observedGeneration}=$generation" --timeout=20s &&
  during_pause=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ $during_pause == "$before_pause" ]] &&
  echo 'No new ReplicaSet while paused.'

# expect-exit: 0
# expect-output: ^deployment.apps/webapp resumed$
kd-deploy rollout resume deployment/webapp

# expect-exit: 0
# expect-output: ^deployment "webapp" successfully rolled out$
kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: \AOne rollout applied the image and environment changes\.\n\Z
after_resume=$(kd-deploy get rs -l app=webapp -o name) &&
  after_count=$(awk 'END {print NR}' <<<"$after_resume") &&
  final_template=$(kd-deploy get deployment webapp -o \
    'jsonpath={.spec.template.spec.containers[0].image}{"|"}{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}') &&
  [[ $after_count -eq $((before_count + 1)) && $final_template == "nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9|practice" ]] &&
  printf 'One rollout applied the image and environment changes.\n'

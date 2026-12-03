#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment.apps/webapp patched$
kd-deploy patch deployment webapp --type=strategic --patch \
  '{"metadata":{"annotations":{"kubernetes.io/change-cause":"Intentionally unpullable image"}},"spec":{"progressDeadlineSeconds":25,"template":{"spec":{"containers":[{"name":"nginx","image":"registry.invalid/nginx:never-published"}]}}}}'

# expect-exit: 0
# expect-output: ^Failed as expected: 
# expect-output: ^error: deployment "webapp" exceeded its progress deadline$
kd-must-fail 'deployment "webapp" exceeded its progress deadline' \
  kd-deploy rollout status deployment/webapp --timeout=90s

# expect-exit: 0
# expect-output: \AProgressing condition: False\|ProgressDeadlineExceeded\n\Z
condition=$(kd-deploy get deployment webapp -o \
  'jsonpath={range .status.conditions[?(@.type=="Progressing")]}{.status}{"|"}{.reason}{end}') &&
  [[ $condition == 'False|ProgressDeadlineExceeded' ]] &&
  printf 'Progressing condition: %s\n' "$condition"

# expect-exit: 0
# expect-output: ^webapp-[a-z0-9]+\s+[1-9]\s+[1-9]\s+0\s
kd-deploy get rs -l app=webapp

# expect-exit: 0
# expect-output: ^webapp-\S+\s+0/1\s+(ErrImagePull|ImagePullBackOff)\s
kd-deploy get pods -l app=webapp

# expect-exit: 0
# expect-output: registry\.invalid/nginx:never-published
# expect-output: Reason:\s+(ErrImagePull|ImagePullBackOff)
kd-deploy describe pods -l app=webapp

#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/root-refused created$
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: root-refused
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML

# expect-exit: 0
# expect-output: ^pod/root-refused condition met$
kd-sc -n sc-lab wait pod/root-refused --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError

# expect-exit: 0
# expect-output: ^container has runAsNonRoot and image will run as root\s
kd-sc -n sc-lab get pod root-refused -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'

# expect-exit: 0
# expect-output: ^Error: container has runAsNonRoot and image will run as root\s
refused_uid=$(kd-sc -n sc-lab get pod root-refused -o jsonpath='{.metadata.uid}')
events=''
for ((attempt = 1; attempt <= 10; attempt++)); do
  events=$(kd-sc --request-timeout=5s -n sc-lab get events \
    --field-selector "involvedObject.uid=$refused_uid,reason=Failed" \
    -o jsonpath='{range .items[*]}{.message}{"\n"}{end}') || break
  if [[ $events == *'container has runAsNonRoot and image will run as root'* ]]; then
    break
  fi
  if ((attempt < 10)); then sleep 1; fi
done
printf '%s\n' "$events"
[[ $events == *'container has runAsNonRoot and image will run as root'* ]]

# Read a kubelet refusal

Predict whether the API server will admit a Pod with `runAsNonRoot: true` and no numeric `runAsUser`. Create `root-refused` in `sc-lab`. BusyBox defaults to UID 0. Wait for Kubernetes to report the container's waiting reason, then read the message and the Pod's matching Failed event.

```bash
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
kd-sc -n sc-lab wait pod/root-refused --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError
kd-sc -n sc-lab get pod root-refused -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'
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
```

Expect the API server to create the Pod and the kubelet to report `CreateContainerConfigError`. The status message and event both contain `container has runAsNonRoot and image will run as root`. Leave the Pod for the next step.

Kind 1.37 permits the creation in `sc-lab`. On the hosted cluster an admission plugin may reject the Pod earlier. If that happens, the API error identifies the admission decision and there is no kubelet status to prove this exercise.

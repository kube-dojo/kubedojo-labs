#!/bin/bash
set -euo pipefail
for color in blue green; do
  image=nginx:1.25
  if [[ $color == green ]]; then image=nginx:1.26; fi
  cat <<YAML | kubectl create -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $color
  namespace: strategies
spec:
  replicas: 3
  selector:
    matchLabels: {app: demo, version: $color}
  template:
    metadata:
      labels: {app: demo, version: $color}
    spec:
      containers:
      - name: nginx
        image: $image
YAML
  kubectl rollout status deployment/"$color" -n strategies --timeout=90s
done
kubectl expose deployment blue -n strategies --name=demo-svc --port=80
wait_for_backends() {
  local color=$1
  local deadline=$((SECONDS + 30))
  while (( SECONDS < deadline )); do
    if kubectl get endpointslices -n strategies -l kubernetes.io/service-name=demo-svc -o json |
      jq -e --arg color "$color" '
        [ .items[].endpoints[] | select(.conditions.ready) | .targetRef.name ] |
        length == 3 and all(.[]; startswith($color + "-"))
      ' >/dev/null; then
      return 0
    fi
    sleep 1
  done
  echo "Timed out waiting for $color backends." >&2
  return 1
}
wait_for_backends blue
kubectl patch service demo-svc -n strategies -p '{"spec":{"selector":{"version":"green"}}}'
wait_for_backends green
kubectl get service demo-svc -n strategies -o jsonpath='{.spec.selector.version}' > "$HOME/active-version.txt"

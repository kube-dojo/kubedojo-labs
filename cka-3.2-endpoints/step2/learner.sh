#!/bin/bash
# expect-exit: 0
# expect-output: ^web-\S+$
POD=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].metadata.name}') && [ -n "$POD" ] && echo "$POD"

# expect-exit: 0
READY="{.items[*].endpoints[?(@.targetRef.name==\"$POD\")].conditions.ready}"

# expect-exit: 0
SERVING="{.items[*].endpoints[?(@.targetRef.name==\"$POD\")].conditions.serving}"

# expect-exit: 0
kubectl -n endpoints-lab exec "$POD" -- touch /tmp/drain

# expect-exit: 0
# expect-output: ^PASS: false$
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"

# expect-exit: 0
# expect-output: ^web-\S+\s+0/1\s+Running\s+0\s
kubectl -n endpoints-lab get pod "$POD"

# expect-exit: 0
# expect-output: ^web-\S+ ready=false serving=false terminating=false$
# expect-output: (?:web-\S+ ready=true serving=true terminating=false\n(?:.*\n)*?){2}
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready} serving={.conditions.serving} terminating={.conditions.terminating}{"\n"}{end}'

# expect-exit: 0
# expect-output: ^PASS: 2$
kd-wait 2 kd-count kubectl -n endpoints-lab get endpoints web -o jsonpath='{.subsets[*].addresses[*].ip}'

# expect-exit: 0
# expect-output: ^web\s+\d+\.\d+\.\d+\.\d+:80,\d+\.\d+\.\d+\.\d+:80\s
kubectl -n endpoints-lab get endpoints web

# expect-exit: 0
# expect-output: ^service/web patched$
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":true}}'

# expect-exit: 0
# expect-output: ^PASS: true$
kd-wait true kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"

# expect-exit: 0
# expect-output: \Afalse\n\Z
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$SERVING{\"\n\"}"

# expect-exit: 0
# expect-output: ^service/web patched$
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":false}}'

# expect-exit: 0
# expect-output: ^PASS: false$
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"

# expect-exit: 0
kubectl -n endpoints-lab exec "$POD" -- rm /tmp/drain

# expect-exit: 0
# expect-output: ^PASS: true true true$
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

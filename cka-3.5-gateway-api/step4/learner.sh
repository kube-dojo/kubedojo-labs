#!/bin/bash
# expect-exit: 0
# expect-output: ^httproute\.gateway\.networking\.k8s\.io/canary created$
kubectl apply -n team-a -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: canary
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - canary.example.com
  rules:
  - backendRefs:
    - name: api-v1
      port: 80
      weight: 80
    - name: api-v2
      port: 80
      weight: 20
EOF

# expect-exit: 0
# expect-output: ^PASS team-a/canary Accepted: True Accepted$
kd-route team-a canary Accepted True Accepted

# expect-exit: 0
# expect-output: ^PASS canary\.example\.com /: api-v1 \[200\]$
kd-http 'api-v1 [200]' canary.example.com /

# expect-exit: 0
# expect-output: ^ADDR=\d+\.\d+\.\d+\.\d+$
ADDR=$(kubectl get gateway web-gw -n infra -o jsonpath='{.status.addresses[0].value}') && echo "ADDR=$ADDR"

# expect-exit: 0
# expect-output: ^\s*\d+ api-v1$
# expect-output: ^\s*\d+ api-v2$
# expect-output: \A\s*\d+ api-v1\n\s*\d+ api-v2\n?\Z
SPLIT=$(kubectl exec client -n team-a -- sh -c 'for i in $(seq 1 100); do curl -fsS --max-time 5 -H "Host: canary.example.com" "http://$0/" || exit 1; echo; done' "$ADDR") && sort <<<"$SPLIT" | uniq -c

#!/bin/bash
# expect-exit: 0
# expect-output: ^No "skipping network policies" line in the kindnet log\.$
if KN=$(kubectl -n kube-system logs daemonset/kindnet 2>/dev/null); then grep -i 'skipping network policies' <<<"$KN" || echo 'No "skipping network policies" line in the kindnet log.'; else echo 'No kindnet log here: rely on the traffic tests below.'; fi

# expect-exit: 0
# expect-output: ^control: 10\.244\.\d+\.\d+$
CONTROL_IP=$(kubectl -n trace-lab get pod control -o jsonpath='{.status.podIP}') && [ -n "$CONTROL_IP" ] && echo "control: $CONTROL_IP"

# expect-exit: 0
# expect-output: ^PASS ok: http://10\.244\.\d+\.\d+$
kd-http ok "http://$CONTROL_IP"

# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/deny-trace-backend created$
kubectl -n trace-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-trace-backend
spec:
  podSelector:
    matchLabels:
      app: trace-backend
  policyTypes:
  - Ingress
EOF

# expect-exit: 0
# expect-output: ^PASS dns: trace-svc -> 10\.96\.\d+\.\d+$
kd-dns trace-svc "$SVC_IP"

# expect-exit: 0
# expect-output: ^PASS timeout: http://trace-svc$
kd-wait-http timeout http://trace-svc

# expect-exit: 0
# expect-output: command terminated with exit code 28
# expect-output: ^PASS timeout: http://10\.244\.\d+\.\d+$
kd-http timeout "http://$EP_IP"

# expect-exit: 0
# expect-output: ^PASS ok: http://10\.244\.\d+\.\d+$
kd-http ok "http://$CONTROL_IP"

# expect-exit: 0
# expect-output: ^trace-svc-\S+\s+IPv4\s+80\s+10\.244\.\d+\.\d+,10\.244\.\d+\.\d+\s
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc

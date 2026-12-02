#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-headless created$
kubectl -n endpoints-lab apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
  - port: 80
EOF

# expect-exit: 0
# expect-output: ^web\s+ClusterIP\s+\d+\.\d+\.\d+\.\d+\s
# expect-output: ^web-headless\s+ClusterIP\s+None\s
kubectl -n endpoints-lab get svc web web-headless

# expect-exit: 0
# expect-output: ^PASS: 3$
kd-wait 3 kd-dns-count web-headless

# expect-exit: 0
# expect-output: \A1\n\Z
kd-dns-count web

# expect-exit: 0
kubectl -n endpoints-lab exec "$POD" -- touch /tmp/drain

# expect-exit: 0
# expect-output: ^PASS: 2$
kd-wait 2 kd-dns-count web-headless

# expect-exit: 0
kubectl -n endpoints-lab exec "$POD" -- rm /tmp/drain

# expect-exit: 0
# expect-output: ^PASS: 3$
kd-wait 3 kd-dns-count web-headless

# expect-exit: 0
# expect-output: ^PASS: true true true$
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

#!/bin/bash
# expect-exit: 0
# expect-output: "name":"http"
kubectl -n services-lab get deployment web -o jsonpath='{.spec.template.spec.containers[0].ports}{"\n"}'

# expect-exit: 0
# expect-output: ^service/web created$
kubectl -n services-lab apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
  - name: web
    port: 80
    targetPort: http
EOF

# expect-exit: 0
# expect-output: ^web\s+ClusterIP\s+\d+\.\d+\.\d+\.\d+\s+<none>\s+80/TCP\s
kubectl -n services-lab get svc web

# expect-exit: 0
# expect-output: ^PASS: web has 2 ready endpoints$
kd-wait-ready web 2

# expect-exit: 0
# expect-output: ^web-\S+\s+IPv4\s+80\s+\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+\s
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title http://web

# expect-exit: 0
WEB_IP=$(kubectl -n services-lab get svc web -o jsonpath='{.spec.clusterIP}')

# expect-exit: 0
# expect-output: ^kubernetes\s+10\.96\.0\.0/16\s
kubectl get servicecidrs

# expect-exit: 0
# expect-output: \sservices/services-lab/web\s
kubectl get ipaddresses "$WEB_IP"

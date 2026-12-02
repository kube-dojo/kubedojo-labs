#!/bin/bash
# expect-exit: 0
# expect-output: ^web-headless\s+ClusterIP\s+None\s+<none>\s+80/TCP\s
# expect-output: ^api-alias\s+ExternalName\s+<none>\s+kubernetes\.default\.svc\.cluster\.local\s+<none>\s
kubectl -n dns-lab get service web-headless api-alias

# expect-exit: 0
# expect-output: ^web-headless-\S+\s+IPv4\s+8080\s+\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+\s
kubectl -n dns-lab get endpointslices -l kubernetes.io/service-name=web-headless

# expect-exit: 0
# expect-output: \A\d+\.\d+\.\d+\.\d+\n\d+\.\d+\.\d+\.\d+\n\Z
kubectl -n dns-lab exec client -- dig +short web-headless.dns-lab.svc.cluster.local

# expect-exit: 0
# expect-output: \A0 100 80 web\.dns-lab\.svc\.cluster\.local\.\n\Z
kubectl -n dns-lab exec client -- dig +short SRV _http._tcp.web.dns-lab.svc.cluster.local

# expect-exit: 0
# expect-output: \A(0 50 8080 \d+-\d+-\d+-\d+\.web-headless\.dns-lab\.svc\.cluster\.local\.\n){2}\Z
kubectl -n dns-lab exec client -- dig +short SRV _http._tcp.web-headless.dns-lab.svc.cluster.local

# expect-exit: 0
# expect-output: \Akubernetes\.default\.svc\.cluster\.local\.\n10\.96\.0\.1\n\Z
kubectl -n dns-lab exec client -- dig +short api-alias.dns-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^client Pod IP: \d+\.\d+\.\d+\.\d+$
CLIENT_IP=$(kubectl -n dns-lab get pod client -o jsonpath='{.status.podIP}') && echo "client Pod IP: $CLIENT_IP"

# expect-exit: 0
# expect-output: ^the Pod record returns the client IP$
test "$(kubectl -n dns-lab exec client -- dig +short "${CLIENT_IP//./-}.dns-lab.pod.cluster.local")" = "$CLIENT_IP" && echo 'the Pod record returns the client IP'

# expect-exit: 0
# expect-output: \A10\.0\.0\.99\n\Z
kubectl -n dns-lab exec client -- dig +short 10-0-0-99.dns-lab.pod.cluster.local

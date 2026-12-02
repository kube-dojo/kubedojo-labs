#!/bin/bash
# expect-exit: 0
# expect-output: ^kube-dns ClusterIP: 10\.96\.0\.10$
DNS_IP=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}') && echo "kube-dns ClusterIP: $DNS_IP"

# expect-exit: 0
# expect-output: ^pod/custom-dns created$
kubectl -n dns-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: custom-dns
spec:
  dnsPolicy: None
  dnsConfig:
    nameservers:
    - ${DNS_IP:?read the kube-dns ClusterIP first}
    searches:
    - dns-other.svc.cluster.local
    options:
    - name: ndots
      value: "2"
  containers:
  - name: client
    image: registry.k8s.io/e2e-test-images/agnhost:2.39
EOF

# expect-exit: 0
# expect-output: ^pod/custom-dns condition met$
kubectl -n dns-lab wait --for=condition=Ready pod/custom-dns --timeout=90s

# expect-exit: 0
# expect-output: \Asearch dns-other\.svc\.cluster\.local\nnameserver 10\.96\.0\.10\noptions ndots:2\n\Z
kubectl -n dns-lab exec custom-dns -- cat /etc/resolv.conf

# expect-exit: 0
# expect-output: ^web resolves to the dns-other Service$
test "$(kubectl -n dns-lab exec custom-dns -- dig +short +search web)" = "$OTHER_IP" && echo 'web resolves to the dns-other Service'

# expect-exit: 0
# expect-output: ^the full name still resolves to the dns-lab Service$
test "$(kubectl -n dns-lab exec custom-dns -- dig +short web.dns-lab.svc.cluster.local)" = "$WEB_IP" && echo 'the full name still resolves to the dns-lab Service'

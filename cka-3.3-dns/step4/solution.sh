#!/bin/bash
set -euo pipefail
dns_ip=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}')
[ -n "$dns_ip" ]
kubectl -n dns-lab apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: custom-dns
spec:
  dnsPolicy: None
  dnsConfig:
    nameservers:
    - $dns_ip
    searches:
    - dns-other.svc.cluster.local
    options:
    - name: ndots
      value: "2"
  containers:
  - name: client
    image: registry.k8s.io/e2e-test-images/agnhost:2.39
YAML
kubectl -n dns-lab wait --for=condition=Ready pod/custom-dns --timeout=90s

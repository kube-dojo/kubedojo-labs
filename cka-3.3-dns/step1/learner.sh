#!/bin/bash
# expect-exit: 0
# expect-output: ^deployment "coredns" successfully rolled out$
kubectl -n kube-system rollout status deployment/coredns --timeout=90s

# expect-exit: 0
# expect-output: ^kube-dns\s+ClusterIP\s+10\.96\.0\.10\s+<none>\s+53/UDP,53/TCP,9153/TCP\s
kubectl -n kube-system get service kube-dns

# expect-exit: 0
# expect-output: ^kube-dns-\S+\s+IPv4\s+\S*9153\S*\s+\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+\s
kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns

# expect-exit: 0
# expect-output: ^2 registry\.k8s\.io/coredns/coredns:v1\.14\.6 Default$
kubectl -n kube-system get deployment coredns \
  -o jsonpath='{.spec.replicas} {.spec.template.spec.containers[0].image} {.spec.template.spec.dnsPolicy}{"\n"}'

# expect-exit: 0
# expect-output: ^ +cache 30 \{\n +disable success cluster\.local\n +disable denial cluster\.local\n +\}$
# expect-output: ^ +kubernetes cluster\.local in-addr\.arpa ip6\.arpa \{\n +pods insecure\n +fallthrough in-addr\.arpa ip6\.arpa\n +ttl 30\n +\}$
# expect-output: ^ +reload$
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}'

# expect-exit: 0
# expect-output: ^search dns-lab\.svc\.cluster\.local svc\.cluster\.local cluster\.local( |$)
# expect-output: ^nameserver 10\.96\.0\.10$
# expect-output: ^options ndots:5$
kubectl -n dns-lab exec client -- cat /etc/resolv.conf

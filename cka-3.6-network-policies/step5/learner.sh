#!/bin/bash
# expect-exit: 0
# expect-output: ^allow-backend-to-database\s+tier=database\s
# expect-output: ^allow-frontend-to-backend\s+tier=backend\s
# expect-output: ^backend-allow-database\s+tier=backend\s
# expect-output: ^backend-allow-dns\s+tier=backend\s
# expect-output: ^backend-deny-egress\s+tier=backend\s
# expect-output: ^deny-all-ingress\s+<none>\s
kubectl -n netpol-lab get networkpolicy

# expect-exit: 0
# expect-output: ^\s+PodSelector:\s+<none> \(Allowing the specific traffic to all pods in this namespace\)$
# expect-output: ^\s+<none> \(Selected pods are isolated for ingress connectivity\)$
# expect-output: ^\s+Not affecting egress traffic$
# expect-output: ^\s+Policy Types: Ingress$
# expect-output: ^\s+To Port: 53/UDP$
# expect-output: ^\s+To Port: 53/TCP$
# expect-output: ^\s+NamespaceSelector: kubernetes\.io/metadata\.name=kube-system$
# expect-output: ^\s+PodSelector: k8s-app=kube-dns$
kubectl -n netpol-lab describe networkpolicy deny-all-ingress backend-allow-dns

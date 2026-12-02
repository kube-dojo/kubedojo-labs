#!/bin/bash
# expect-exit: 0
# expect-output: ^kube-proxy\s+1\s+1\s+1\s
kubectl -n kube-system get daemonset kube-proxy

# expect-exit: 0
# expect-output: ^apiVersion: kubeproxy\.config\.k8s\.io/v1alpha1$
# expect-output: ^clusterCIDR: 10\.244\.0\.0/16$
# expect-output: ^mode: "?iptables"?$
PROXY_CFG=$(kubectl -n kube-system get configmap kube-proxy -o jsonpath='{.data.config\.conf}') && grep -E '^(apiVersion|clusterCIDR|mode):' <<<"$PROXY_CFG"

# expect-exit: 0
# expect-output: Using iptables Proxier
kubectl -n kube-system logs daemonset/kube-proxy | grep -m1 'Proxier'

# expect-exit: 0
# expect-output: ^/\S*/iptables-save$
for tool in iptables-save nft; do command -v "$tool" || echo "$tool: not installed"; done

# expect-exit: 0
# expect-output: ^-A KUBE-SERVICES -d 10\.96\.\d+\.\d+/32 -p tcp -m comment --comment "cni-lab/web:80-80 cluster IP" -m tcp --dport 80 -j KUBE-SVC-
sudo iptables-save -t nat | grep -F -- '"cni-lab/web:80-80 cluster IP"'

# expect-exit: 0
# expect-output: ^configmap/cni-facts patched$
kubectl -n cni-lab patch configmap cni-facts --type=merge -p '{"data":{"proxyMode":"iptables"}}'

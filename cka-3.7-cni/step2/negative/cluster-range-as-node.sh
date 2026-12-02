#!/bin/bash
# Leaves only node-pod-ranges unmet: serviceCIDRs is right, but nodePodCIDRs
# holds the cluster-wide --cluster-cidr instead of this node's slice of it.
set -euo pipefail
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
[ -n "$node" ]
node_cidrs=$(kubectl get node "$node" -o jsonpath='{.spec.podCIDRs[*]}')
svc_cidrs=$(kubectl get servicecidr kubernetes -o jsonpath='{.spec.cidrs[*]}')
[ -n "$svc_cidrs" ]
kcm=$(kubectl -n kube-system get pods -l component=kube-controller-manager -o jsonpath='{.items[0].spec.containers[0].command}')
wrong=$(grep -oE -- '--cluster-cidr=[^"]*' <<<"$kcm" | head -n 1 | cut -d= -f2 | tr ',' ' ')
if [ -z "$wrong" ] || [ "$wrong" = "${node_cidrs:-none}" ]; then
  wrong=192.0.2.0/24
fi
kubectl -n cni-lab patch configmap cni-facts --type=merge \
  -p "{\"data\":{\"nodePodCIDRs\":\"$wrong\",\"serviceCIDRs\":\"$svc_cidrs\"}}"

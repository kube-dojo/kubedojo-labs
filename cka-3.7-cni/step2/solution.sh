#!/bin/bash
set -euo pipefail
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
[ -n "$node" ]
node_cidrs=$(kubectl get node "$node" -o jsonpath='{.spec.podCIDRs[*]}')
svc_cidrs=$(kubectl get servicecidr kubernetes -o jsonpath='{.spec.cidrs[*]}')
[ -n "$svc_cidrs" ]
kubectl -n cni-lab patch configmap cni-facts --type=merge \
  -p "{\"data\":{\"nodePodCIDRs\":\"${node_cidrs:-none}\",\"serviceCIDRs\":\"$svc_cidrs\"}}"

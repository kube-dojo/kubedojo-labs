#!/bin/bash
# Leaves only service-ranges unmet: nodePodCIDRs is right, but serviceCIDRs
# holds kubeadm's default Service range instead of the one the cluster uses.
set -euo pipefail
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
[ -n "$node" ]
node_cidrs=$(kubectl get node "$node" -o jsonpath='{.spec.podCIDRs[*]}')
svc_cidrs=$(kubectl get servicecidr kubernetes -o jsonpath='{.spec.cidrs[*]}')
wrong=10.96.0.0/12
[ "$svc_cidrs" != "$wrong" ] || wrong=10.96.0.0/16
kubectl -n cni-lab patch configmap cni-facts --type=merge \
  -p "{\"data\":{\"nodePodCIDRs\":\"${node_cidrs:-none}\",\"serviceCIDRs\":\"$wrong\"}}"

#!/bin/bash
# Step 2: cni-facts records this node's Pod ranges (nodePodCIDRs, "none" when
# the node has no allocation) and the cluster's Service ranges (serviceCIDRs).
# Pod ranges are compared with the node object; Service ranges with the API
# server's own --service-cluster-ip-range flag, an independent source.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
facts=$(kubectl -n cni-lab get configmap cni-facts -o jsonpath='{.data.nodePodCIDRs}|{.data.serviceCIDRs}' 2>/dev/null) ||
  fail "ConfigMap cni-facts not found in cni-lab"
got_pod=${facts%%|*}
got_svc=${facts#*|}
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}' 2>/dev/null) || fail "cannot list the nodes"
[ -n "$node" ] || fail "the cluster has no node"
want_pod=$(kubectl get node "$node" -o jsonpath='{.spec.podCIDRs[*]}' 2>/dev/null) || fail "cannot read node $node"
want_pod=${want_pod:-none}
command=$(kubectl -n kube-system get pods -l component=kube-apiserver -o jsonpath='{.items[0].spec.containers[0].command}' 2>/dev/null) ||
  fail "cannot read the kube-apiserver Pod in kube-system"
flag=$(grep -oE -- '--service-cluster-ip-range=[^"]*' <<<"$command" | head -n 1)
[ -n "$flag" ] || fail "the kube-apiserver Pod has no --service-cluster-ip-range flag to compare with"
want_svc=$(tr ',' ' ' <<<"${flag#*=}")
[ -n "$got_pod" ] || fail "cni-facts has no nodePodCIDRs yet: record node $node's Pod ranges"
[ "$got_pod" = "$want_pod" ] || fail "nodePodCIDRs is '$got_pod', but node $node holds '$want_pod'"
[ -n "$got_svc" ] || fail "cni-facts has no serviceCIDRs yet: record the Service ranges"
[ "$got_svc" = "$want_svc" ] || fail "serviceCIDRs is '$got_svc', but the API server allocates from '$want_svc'"
echo "PASS: node $node holds $want_pod and Services are allocated from $want_svc."
exit 0

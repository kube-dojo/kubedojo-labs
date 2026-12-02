#!/bin/bash
# Step 5: cni-facts records, as proxyMode, the Service mode this node's state
# proves for Service web: iptables when the nat table holds kube-proxy's
# "cni-lab/web:80-80 cluster IP" rule, nftables when kube-proxy's nftables
# table holds web's ClusterIP, ipvs when kube-ipvs0 carries it, none when no
# kube-proxy DaemonSet exists. Each node tool is used only when installed; a
# running kube-proxy with no state found fails closed instead of guessing.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
got=$(kubectl -n cni-lab get configmap cni-facts -o jsonpath='{.data.proxyMode}' 2>/dev/null) ||
  fail "ConfigMap cni-facts not found in cni-lab"
[ -n "$got" ] || fail "cni-facts has no proxyMode yet: record the mode the node state proved"
ip=$(kubectl -n cni-lab get service web -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "Service web not found in cni-lab; step 4 creates it"
[ -n "$ip" ] || fail "Service web has no ClusterIP"
exact="(^|[^0-9.])${ip//./\\.}([^0-9]|\$)"
want=
if command -v iptables-save >/dev/null 2>&1 && rules=$(sudo iptables-save -t nat 2>/dev/null) &&
    grep -qF -- '"cni-lab/web:80-80 cluster IP"' <<<"$rules"; then
  want=iptables
elif command -v nft >/dev/null 2>&1 && table=$(sudo nft list table ip kube-proxy 2>/dev/null) &&
    grep -qE -- "$exact" <<<"$table"; then
  want=nftables
elif addrs=$(ip -o addr show dev kube-ipvs0 2>/dev/null) && grep -qE -- "$exact" <<<"$addrs"; then
  want=ipvs
else
  sets=$(kubectl -n kube-system get daemonsets -o name 2>/dev/null) || fail "cannot list the DaemonSets in kube-system"
  grep -qx 'daemonset.apps/kube-proxy' <<<"$sets" &&
    fail "kube-proxy runs, but this node shows no iptables, nftables or IPVS state for web's ClusterIP $ip"
  want=none
fi
[ "$got" = "$want" ] || fail "proxyMode is '$got', but this node's state for Service web proves '$want'"
echo "PASS: proxyMode is $want, as this node's state for Service web proves."
exit 0

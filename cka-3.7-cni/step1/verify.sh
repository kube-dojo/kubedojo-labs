#!/bin/bash
# Step 1: cni-facts records, as cniConfig, the CNI configuration file the
# runtime loads on this node: the first .conf, .conflist or .json file in
# /etc/cni/net.d in byte order. The file list is read from the node itself,
# never assumed, so the check holds for any plugin.
# Exit 0 when met, 1 when not. A failed kubectl or ls call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
got=$(kubectl -n cni-lab get configmap cni-facts -o jsonpath='{.data.cniConfig}' 2>/dev/null) ||
  fail "ConfigMap cni-facts not found in cni-lab"
[ -n "$got" ] || fail "cni-facts has no cniConfig yet: record the file name"
files=$(sudo ls -1 /etc/cni/net.d/ 2>/dev/null) || fail "cannot list /etc/cni/net.d on this node"
want=$(grep -E '\.(conf|conflist|json)$' <<<"$files" | LC_ALL=C sort | head -n 1)
[ -n "$want" ] || fail "no .conf, .conflist or .json file in /etc/cni/net.d on this node"
[ "$got" = "$want" ] ||
  fail "cniConfig is '$got', but the runtime loads '$want', the first configuration file in byte order"
echo "PASS: cniConfig is $want, the CNI configuration the runtime loads on this node."
exit 0

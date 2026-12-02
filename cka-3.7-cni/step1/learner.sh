#!/bin/bash
# expect-exit: 0
# expect-output: ^kube-system\s+kindnet\s+1\s+1\s+1\s
# expect-output: ^kube-system\s+kube-proxy\s+1\s+1\s+1\s
kubectl get daemonsets -A

# expect-exit: 0
# expect-output: ^10-kindnet\.conflist$
# expect-output: ^host-local$
# expect-output: ^ptp$
sudo ls /etc/cni/net.d/ /opt/cni/bin/

# expect-exit: 0
# expect-output: ^10-kindnet\.conflist$
CNI_CONF=$(sudo ls /etc/cni/net.d/ | grep -E '\.(conf|conflist|json)$' | LC_ALL=C sort | head -n 1) && [ -n "$CNI_CONF" ] && echo "$CNI_CONF"

# expect-exit: 0
# expect-output: "name":\s*"kindnet"
# expect-output: "type":\s*"ptp"
# expect-output: "type":\s*"host-local"
sudo cat "/etc/cni/net.d/$CNI_CONF"

# expect-exit: 0
# expect-output: ^configmap/cni-facts patched$
kubectl -n cni-lab patch configmap cni-facts --type=merge -p "{\"data\":{\"cniConfig\":\"$CNI_CONF\"}}"

# expect-exit: 0
# expect-output: \A10-kindnet\.conflist\n\Z
kubectl -n cni-lab get configmap cni-facts -o jsonpath='{.data.cniConfig}{"\n"}'

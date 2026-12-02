#!/bin/bash
set -euo pipefail
conf=$(sudo ls /etc/cni/net.d/ | grep -E '\.(conf|conflist|json)$' | LC_ALL=C sort | head -n 1)
[ -n "$conf" ]
kubectl -n cni-lab patch configmap cni-facts --type=merge -p "{\"data\":{\"cniConfig\":\"$conf\"}}"

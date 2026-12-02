#!/bin/bash
# Leaves only loaded-config-recorded unmet: cni-facts records a configuration
# file name the runtime does not load on this node.
set -euo pipefail
kubectl -n cni-lab patch configmap cni-facts --type=merge -p '{"data":{"cniConfig":"zz-not-loaded.conflist"}}'

#!/bin/bash
# Leaves only proxy-mode-proved unmet: cni-facts records a mode the node state
# does not show for Service web (nftables, on a node whose nat table holds the
# iptables rule).
set -euo pipefail
kubectl -n cni-lab patch configmap cni-facts --type=merge -p '{"data":{"proxyMode":"nftables"}}'

#!/bin/bash
# The author path proves the mode from node state before recording it.
set -euo pipefail
sudo iptables-save -t nat | grep -F -- '"cni-lab/web:80-80 cluster IP"'
kubectl -n cni-lab patch configmap cni-facts --type=merge -p '{"data":{"proxyMode":"iptables"}}'

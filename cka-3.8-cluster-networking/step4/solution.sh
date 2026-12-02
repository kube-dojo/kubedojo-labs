#!/bin/bash
# Read-only step: the author path reads the proxy mode and compares the node's
# DNAT targets with the ready endpoints for whichever mode the node runs.
set -euo pipefail
kubectl -n kube-system get configmap kube-proxy -o jsonpath='{.data.config\.conf}' | grep -E '^mode:'
kd-dnat trace-lab/trace-svc

#!/bin/bash
# Read-only step: the author path reads the same objects the transcript reads.
set -euo pipefail
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}'
kubectl -n dns-lab exec client -- cat /etc/resolv.conf

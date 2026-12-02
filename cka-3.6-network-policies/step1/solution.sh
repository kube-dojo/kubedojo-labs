#!/bin/bash
# Read-only step: the author path reads the tiers and proves the baseline.
set -euo pipefail
kubectl -n netpol-lab get pods -L tier
backend_ip=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}')
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}')
[ -n "$backend_ip" ] && [ -n "$database_ip" ]
kubectl -n kube-system get daemonsets
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$backend_ip/"
kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/"
kd-dns succeeds backend database.netpol-lab.svc.cluster.local

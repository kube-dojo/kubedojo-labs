#!/bin/bash
# Read-only step: the author path resolves the Service the way the transcript does.
set -euo pipefail
svc_ip=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}')
[ -n "$svc_ip" ]
kubectl -n trace-lab exec client -- cat /etc/resolv.conf
kd-dns trace-svc "$svc_ip"
kd-dns trace-svc.trace-lab.svc.cluster.local. "$svc_ip"

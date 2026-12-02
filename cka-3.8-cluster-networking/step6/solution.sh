#!/bin/bash
# Read-only step: the author path sends one request, then reads the node's
# conntrack table for the ClusterIP when the node has the tool.
set -euo pipefail
svc_ip=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}')
[ -n "$svc_ip" ]
kd-http ok http://trace-svc
if command -v conntrack >/dev/null; then
  sudo conntrack -L -p tcp -d "$svc_ip"
else
  echo 'conntrack is not installed on this node'
fi

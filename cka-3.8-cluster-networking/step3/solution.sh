#!/bin/bash
# Read-only step: the author path sends the same two requests.
set -euo pipefail
ep_ip=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc -o jsonpath='{.items[0].endpoints[0].addresses[0]}')
[ -n "$ep_ip" ]
kd-http ok http://trace-svc
kd-http ok "http://$ep_ip"

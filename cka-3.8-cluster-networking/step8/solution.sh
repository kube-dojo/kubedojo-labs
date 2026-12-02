#!/bin/bash
set -euo pipefail
kubectl -n trace-lab delete networkpolicy deny-trace-backend
kd-wait-http ok http://trace-svc

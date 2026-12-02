#!/bin/bash
# Leaves only selector-repaired unmet: web-broken exists with the selector
# kubectl create service wrote, app=web-broken, which matches no Pod.
set -euo pipefail
kubectl -n services-lab create service clusterip web-broken --tcp=80:80
kd-wait-ready web-broken 0

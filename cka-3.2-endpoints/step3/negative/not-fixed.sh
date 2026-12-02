#!/bin/bash
# Leaves only selector-fixed unmet: broken exists with the selector kubectl
# create service wrote, app=broken, and an empty slice.
set -euo pipefail
kubectl -n endpoints-lab create service clusterip broken --tcp=80:80
kd-wait IPv4 kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken -o jsonpath='{.items[*].addressType}'

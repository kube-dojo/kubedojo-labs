#!/bin/bash
set -euo pipefail
kubectl -n endpoints-lab get service broken >/dev/null 2>&1 ||
  kubectl -n endpoints-lab create service clusterip broken --tcp=80:80
kubectl -n endpoints-lab set selector service broken app=web
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

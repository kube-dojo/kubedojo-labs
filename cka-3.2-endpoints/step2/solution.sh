#!/bin/bash
set -euo pipefail
pod=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
[ -n "$pod" ]
ready="{.items[*].endpoints[?(@.targetRef.name==\"$pod\")].conditions.ready}"
kubectl -n endpoints-lab exec "$pod" -- touch /tmp/drain
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$ready"
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":true}}'
kd-wait true kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$ready"
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":false}}'
kubectl -n endpoints-lab exec "$pod" -- rm /tmp/drain
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

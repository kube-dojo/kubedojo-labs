#!/bin/bash
set -euo pipefail
kubectl -n services-lab get service web-alias >/dev/null 2>&1 ||
  kubectl -n services-lab create service externalname web-alias --external-name=web.services-lab.svc.cluster.local

#!/bin/bash
set -euo pipefail
kubectl -n services-lab get service web-broken >/dev/null 2>&1 ||
  kubectl -n services-lab create service clusterip web-broken --tcp=80:80
kubectl -n services-lab set selector service web-broken app=web
kd-wait-ready web-broken 2

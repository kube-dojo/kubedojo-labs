#!/bin/bash
set -euo pipefail
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Local"}}'
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'
kd-title http://web

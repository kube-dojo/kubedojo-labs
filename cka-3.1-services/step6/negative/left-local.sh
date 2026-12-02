#!/bin/bash
# Leaves only policy-restored unmet: the policy change is made and never restored.
set -euo pipefail
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Local"}}'

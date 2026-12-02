#!/bin/bash
# Leaves only publish-reset unmet: every Pod is Ready again, but the Service
# keeps publishNotReadyAddresses: true.
set -euo pipefail
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":true}}'

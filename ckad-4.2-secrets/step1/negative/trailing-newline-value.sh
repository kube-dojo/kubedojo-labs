#!/bin/bash
set -euo pipefail
# Same keys and type, but api-key carries an extra newline byte.
kd-sec create secret generic app-secret \
  --from-literal=api-key=$'lab-api-key-placeholder\n' \
  --from-literal=db-password='lab-db-password-placeholder'

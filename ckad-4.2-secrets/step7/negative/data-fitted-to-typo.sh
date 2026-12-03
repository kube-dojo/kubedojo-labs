#!/bin/bash
set -euo pipefail
# The module's rejected fix: add the missing key, so the original Pod starts on a retry.
kd-sec patch secret app-secret --type merge -p '{"stringData":{"missing-key":"lab-db-password-placeholder"}}'
kd-sec wait --for=condition=Ready pod/secret-broken --timeout=90s

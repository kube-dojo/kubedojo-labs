#!/bin/bash
# Read-only step: the author path checks the headless and ExternalName answers.
set -euo pipefail
test "$(kubectl -n dns-lab exec client -- dig +short web-headless.dns-lab.svc.cluster.local | wc -l)" -eq 2
kubectl -n dns-lab exec client -- dig +short api-alias.dns-lab.svc.cluster.local | grep -qx 'kubernetes.default.svc.cluster.local.'

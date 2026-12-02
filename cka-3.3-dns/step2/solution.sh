#!/bin/bash
# Read-only step: the author path proves the shadowing comparison directly.
set -euo pipefail
web_ip=$(kubectl -n dns-lab get service web -o jsonpath='{.spec.clusterIP}')
other_ip=$(kubectl -n dns-other get service web -o jsonpath='{.spec.clusterIP}')
test "$(kubectl -n dns-lab exec client -- dig +short +search web)" = "$web_ip"
test "$(kubectl -n dns-lab exec client -- dig +short +search web.dns-other)" = "$other_ip"

#!/bin/bash
# Keep the corrected Cache and add fifo to the policy enumeration.
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd caches.drill.example.com --type=json -p '[{"op":"add","path":"/spec/versions/0/schema/openAPIV3Schema/properties/spec/properties/policy/enum/-","value":"fifo"}]'

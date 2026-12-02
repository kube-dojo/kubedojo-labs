#!/bin/bash
# Keep the corrected Cache and lower the minimum to 64.
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd caches.drill.example.com --type=json -p '[{"op":"replace","path":"/spec/versions/0/schema/openAPIV3Schema/properties/spec/properties/memoryLimit/minimum","value":64}]'

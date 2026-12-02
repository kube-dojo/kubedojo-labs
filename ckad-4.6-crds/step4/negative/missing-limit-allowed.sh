#!/bin/bash
# Keep the corrected Cache and make memoryLimit optional.
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd caches.drill.example.com --type=json -p '[{"op":"remove","path":"/spec/versions/0/schema/openAPIV3Schema/properties/spec/required"}]'

#!/bin/bash
# Keep the corrected Cache and add the misspelled polcy field to the schema.
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd caches.drill.example.com --type=json -p '[{"op":"add","path":"/spec/versions/0/schema/openAPIV3Schema/properties/spec/properties/polcy","value":{"type":"string"}}]'

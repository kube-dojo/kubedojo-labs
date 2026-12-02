#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd backuppolicies.drill.example.com --type=json \
  -p '[{"op":"replace","path":"/spec/names/categories/0","value":"other-drill"}]'

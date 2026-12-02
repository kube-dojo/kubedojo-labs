#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd websites.example.com --type=json -p '[{"op":"replace","path":"/spec/names/shortNames/0","value":"web"}]'

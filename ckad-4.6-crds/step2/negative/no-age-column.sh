#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch crd websites.example.com --type=json -p '[{"op":"remove","path":"/spec/versions/0/additionalPrinterColumns/2"}]'

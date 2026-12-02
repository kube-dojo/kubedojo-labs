#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch bp nightly --type=merge -p '{"spec":{"retentionDays":1}}'

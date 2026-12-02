#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
bash "${BASH_SOURCE[0]%/*}/../../step4/solution.sh"

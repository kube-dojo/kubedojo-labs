#!/bin/bash
set -euo pipefail
bash "${BASH_SOURCE[0]%/*}/../solution.sh"
cdlab patch websites.example.com my-shop --type=merge -p '{"spec":{"replicas":2}}'

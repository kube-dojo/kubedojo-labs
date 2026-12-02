#!/bin/bash
# Read-only step: the author path reads the same objects the transcript reads.
set -euo pipefail
kubectl -n netpol-lab get networkpolicy
kubectl -n netpol-lab describe networkpolicy deny-all-ingress backend-allow-dns

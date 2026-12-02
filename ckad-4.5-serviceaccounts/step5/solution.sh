#!/bin/bash
set -euo pipefail
kubectl --request-timeout=10s -n sa-lab auth whoami --as=system:serviceaccount:sa-lab:dojo-reader
kd-sa-can-i list-pods
kd-sa-can-i get-secrets

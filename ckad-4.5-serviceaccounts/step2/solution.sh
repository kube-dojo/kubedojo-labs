#!/bin/bash
set -euo pipefail
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 ls -1 /var/run/secrets/kubernetes.io/serviceaccount/
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 cat /var/run/secrets/kubernetes.io/serviceaccount/namespace
kd-sa-claims

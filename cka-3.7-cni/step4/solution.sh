#!/bin/bash
set -euo pipefail
kubectl -n cni-lab create service clusterip web --tcp=80:80
kd-retry kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://web/

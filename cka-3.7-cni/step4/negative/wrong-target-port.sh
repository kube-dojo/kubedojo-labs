#!/bin/bash
# Leaves only service-by-name unmet: Service web exists as a ClusterIP with
# selector app=web on port 80, but it targets port 8080, where nginx does not
# listen, so the object looks right and traffic by name fails.
set -euo pipefail
kubectl -n cni-lab create service clusterip web --tcp=80:8080

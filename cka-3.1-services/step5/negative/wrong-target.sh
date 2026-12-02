#!/bin/bash
# Leaves only alias-target unmet: web-alias is an ExternalName, but for the
# NodePort Service's name instead of web.services-lab.svc.cluster.local.
set -euo pipefail
kubectl -n services-lab create service externalname web-alias --external-name=web-np.services-lab.svc.cluster.local

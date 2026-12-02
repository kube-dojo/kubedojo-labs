#!/bin/bash
set -euo pipefail
# Pod listing works, but the Role also grants a write verb.
kubectl --request-timeout=10s -n sa-lab create role pod-reader --verb=get,list,watch,delete --resource=pods
kubectl --request-timeout=10s -n sa-lab create rolebinding dojo-reader-pods --role=pod-reader --serviceaccount=sa-lab:dojo-reader
kd-sa-can-i list-pods
kd-sa-http allowed

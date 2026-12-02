#!/bin/bash
set -euo pipefail
kubectl --request-timeout=10s -n sa-lab create role pod-reader --verb=get,list,watch --resource=pods
kubectl --request-timeout=10s -n sa-lab create rolebinding dojo-reader-pods --role=pod-reader --serviceaccount=sa-lab:dojo-reader
kd-sa-can-i list-pods
kd-sa-http allowed

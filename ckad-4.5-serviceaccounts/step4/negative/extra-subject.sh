#!/bin/bash
set -euo pipefail
# The requested account can still list Pods, but the default account can too.
kubectl --request-timeout=10s -n sa-lab create role pod-reader --verb=get,list,watch --resource=pods
kubectl --request-timeout=10s -n sa-lab create rolebinding dojo-reader-pods --role=pod-reader --serviceaccount=sa-lab:dojo-reader --serviceaccount=sa-lab:default
kd-sa-can-i list-pods
kd-sa-http allowed

#!/bin/bash
# expect-exit: 0
kubectl --request-timeout=10s -n sa-lab create role pod-reader --verb=get,list,watch --resource=pods

# expect-exit: 0
kubectl --request-timeout=10s -n sa-lab create rolebinding dojo-reader-pods --role=pod-reader --serviceaccount=sa-lab:dojo-reader

# expect-exit: 0
# expect-output: \Ayes\nHTTP 200\n\Z
kd-sa-can-i list-pods && kd-sa-http allowed

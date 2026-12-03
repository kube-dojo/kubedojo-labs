#!/bin/bash
# expect-exit: 0
# expect-output: \ADeployment [0-9a-f-]{36} owns replicaset\.apps/webapp-[a-z0-9]+, which owns all three Pods\.\n\Z
deployment_uid=$(kd-deploy get deployment webapp -o jsonpath='{.metadata.uid}') &&
  first_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ $first_rs == replicaset.apps/webapp-* && $first_rs != *$'\n'* ]] &&
  rs_owner=$(kd-deploy get "$first_rs" -o jsonpath='{.metadata.ownerReferences[?(@.controller==true)].uid}') &&
  rs_uid=$(kd-deploy get "$first_rs" -o jsonpath='{.metadata.uid}') &&
  pod_owners=$(kd-deploy get pods -l app=webapp \
    -o 'jsonpath={range .items[*]}{.metadata.ownerReferences[?(@.controller==true)].uid}{"\n"}{end}') &&
  [[ -n $deployment_uid && $rs_owner == "$deployment_uid" && -n $rs_uid ]] &&
  [[ $pod_owners == "$rs_uid"$'\n'"$rs_uid"$'\n'"$rs_uid" ]] &&
  printf 'Deployment %s owns %s, which owns all three Pods.\n' "$deployment_uid" "$first_rs"

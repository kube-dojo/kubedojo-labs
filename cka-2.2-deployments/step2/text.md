# Verify the ownership chain

Compare the controller owner UIDs with the actual Deployment and ReplicaSet UIDs. The `app` label helps find candidates. The owner references prove the chain.

```bash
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
```

Expect one line: `Deployment <uid> owns replicaset.apps/webapp-<suffix>, which owns all three Pods.` There is one ReplicaSet with the Deployment's UID as owner, and all three Pods have that ReplicaSet's UID as owner. The ReplicaSet suffix varies by template. If any test fails, the block stops without printing the line.

This step only reads; it has no check of its own. The block itself is the proof.

# Scale the Deployment

Scale to five replicas. Record the ReplicaSet name first, then compare it with the list after scaling.

```bash
first_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ $first_rs == replicaset.apps/webapp-* && $first_rs != *$'\n'* ]] &&
  echo "Before scaling: $first_rs"
kd-deploy scale deployment webapp --replicas=5
kd-deploy rollout status deployment/webapp --timeout=90s
current_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $current_rs == "$first_rs" && $available == 5 ]] &&
  printf '%s now has five available Pods.\n' "$current_rs"
```

Expect the same ReplicaSet and five available replicas: `deployment.apps/webapp scaled`, `successfully rolled out`, and `replicaset.apps/webapp-<suffix> now has five available Pods.` The module reuses `first_rs` from the previous step; this lab records it again here. If new Pods stay pending, check their scheduling conditions and resource requests: the hosted node's capacity and any LimitRange or ResourceQuota defaults were not verified.

The check counts five Ready Pods, reads the Deployment's counts, and requires one ReplicaSet, still revision 1, with five replicas.

Explain why scaling did not create a new ReplicaSet.

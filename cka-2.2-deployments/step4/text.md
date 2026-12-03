# Roll out a second image

Update the image and the change-cause annotation in one strategic merge patch. Compare the ReplicaSets by owner UID, image, and desired and available counts. The first command records the Deployment UID and the current ReplicaSet, which the module carries over from the ownership step.

```bash
deployment_uid=$(kd-deploy get deployment webapp -o jsonpath='{.metadata.uid}') &&
  first_rs=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ -n $deployment_uid && $first_rs == replicaset.apps/webapp-* && $first_rs != *$'\n'* ]] &&
  echo "Comparing against Deployment $deployment_uid and $first_rs"
kd-deploy patch deployment webapp --type=strategic --patch \
  '{"metadata":{"annotations":{"kubernetes.io/change-cause":"Switch NGINX image"}},"spec":{"template":{"spec":{"containers":[{"name":"nginx","image":"nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e"}]}}}}'
kd-deploy rollout status deployment/webapp --timeout=90s
rows=$(kd-deploy get rs -l app=webapp --no-headers -o \
  'custom-columns=NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].uid,IMAGE:.spec.template.spec.containers[0].image,DESIRED:.spec.replicas,AVAILABLE:.status.availableReplicas') &&
  printf '%s\n' "$rows" &&
  awk -v owner="$deployment_uid" -v old="${first_rs#*/}" -v image="nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e" '
    $2 == owner && $1 == old && $4 == "0" { old_scaled_down++ }
    $2 == owner && $1 != old && $3 == image && $4 == "5" && $5 == "5" { new_available++ }
    END { exit !(NR == 2 && old_scaled_down == 1 && new_available == 1) }
  ' <<<"$rows"
kd-deploy rollout history deployment/webapp
```

Expect two ReplicaSets owned by `webapp`. The old ReplicaSet's desired count is zero, and its AVAILABLE column shows `<none>`. The new one uses the updated image and has five available Pods. If either row is missing, `awk` exits non-zero. History shows `<none>` for revision 1 and `Switch NGINX image` for revision 2.

The check reads the change-cause annotation, the template image and the Deployment's counts, then the ReplicaSets by revision, and counts five Ready Pods carrying the new ReplicaSet's `pod-template-hash` label.

Explain why the change cause shows on revision 2 and not on revision 1.

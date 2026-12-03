# Restore the deadline and undo

Restore the ordinary deadline and undo to the previous retained template. Read the resulting image back from the Deployment.

```bash
kd-deploy patch deployment webapp --type=merge --patch '{"spec":{"progressDeadlineSeconds":600}}'
kd-deploy rollout history deployment/webapp
kd-deploy rollout undo deployment/webapp
kd-deploy rollout status deployment/webapp --timeout=90s
restored=$(kd-deploy get deployment webapp -o jsonpath='{.spec.template.spec.containers[0].image}') &&
  available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $restored == "nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e" && $available == 5 ]] &&
  printf 'Restored %s with five available replicas.\n' "$restored"
kd-deploy rollout history deployment/webapp
```

Expect `deployment.apps/webapp patched`, a history with revisions 1, 2 (`Switch NGINX image`) and 3 (`Intentionally unpullable image`), `deployment.apps/webapp rolled back`, and `successfully rolled out`. The restored line names the second image with five available replicas. The second history no longer lists revision 2: its template is now revision 4, again with `Switch NGINX image`. The failed ReplicaSet remains in history as revision 3, at zero desired replicas.

The check reads the `Progressing` condition (now `True` with `NewReplicaSetAvailable`), the template image and counts, and the ReplicaSets by revision, then requires the restored deadline of 600 seconds.

Explain why the undo produced revision 4 instead of returning to revision 2.

# Roll back twice

Inspect the history of `webapp` in `ckad-deployments`. Undo the last rollout to restore `nginx:1.31.11-alpine`. Wait for completion and inspect history again. Undo to revision 1 and wait for `nginx:1.30.9-alpine` to roll out.

Save the two restored images in order, one per line, to `$HOME/rollback-image.txt`. Check the final revision number. Kubernetes can reuse a ReplicaSet and give it a new revision.

## Hint

Use `kubectl rollout undo deployment/webapp -n ckad-deployments` followed by a second undo with `--to-revision=1`.

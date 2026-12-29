# Scale a Deployment

Create `webapp` in `ckad-deployments` with two replicas of `nginx:1.30.9-alpine`. Wait for readiness and inspect the rollout history. Scale to five replicas and wait again. Save the two ready counts, one per line in order, to `$HOME/ready-replicas.txt`.

Compare the history before and after scaling. The replica count changes while the Pod template stays at revision 1.

## Hint

Use `kubectl scale deployment/webapp -n ckad-deployments --replicas=5`. Read `.status.readyReplicas` with JSONPath.

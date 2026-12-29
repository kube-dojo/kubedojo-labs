# Repair a stalled rollout

Inspect `broken-deploy` in `ckad-deployments`. Identify the incorrect image in the Pod Events. Update the `nginx` container to `nginx:1.30.9-alpine`, wait for all three replicas to become available and save `status.availableReplicas` to `$HOME/fixed-replicas.txt`.

## Hint

Use `kubectl describe pod -n ckad-deployments -l app=broken-deploy` and update the Deployment with `kubectl set image`.

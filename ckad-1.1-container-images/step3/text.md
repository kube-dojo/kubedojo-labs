# Repair a failed image pull

The `broken-app` Deployment in `images-lab` requests `nginx:nonexistent`. Inspect the Pods with `app=broken-app` and read the Events in `kubectl describe pod`. Check for a missing manifest. A registry rate limit or a network failure needs a different fix.

Change the Deployment's `nginx` container to `nginx:alpine`. Wait for the rollout and check the new Pod. Updating the controller makes replacement Pods inherit the fix.

## Hint

Use `kubectl set image deployment/broken-app nginx=nginx:alpine -n images-lab` and `kubectl rollout status`.

# Track two rolling updates

Update the `nginx` container of `webapp` in `ckad-deployments` to `nginx:1.31.11-alpine`, then to `nginx:1.31.11`. Wait for each rollout to finish before starting the next. Match each revision to its image in the rollout history.

Save the final output of `kubectl rollout status deployment/webapp -n ckad-deployments` to `$HOME/rollout-status.txt`.

## Hint

Use `kubectl set image deployment/webapp nginx=nginx:1.31.11-alpine -n ckad-deployments` for the first update.

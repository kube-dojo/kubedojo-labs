# Compare Recreate with rolling updates

Create `drill2` in `strategies` with three replicas of `nginx:1.25`, selector and Pod label `app: drill2` and strategy `Recreate`. Expose the Deployment as Service `drill2` on port 80.

Wait for the initial rollout, update the `nginx` container to `nginx:1.26` and wait for completion. Inspect the Deployment Events for the order of ReplicaSet changes. Save the strategy type to `$HOME/recreate-strategy.txt`.

## Hint

Recreate scales the old ReplicaSet down before starting the new one during an update. Expect an interruption while there are no ready backends.

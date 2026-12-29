# Watch a rolling update

Create `rolling-demo` in `strategies` with four replicas of `nginx:1.25`, selector and Pod label `app: rolling` and an HTTP readiness probe on `/` at port 80. Use `RollingUpdate` with `maxSurge: 1`, `maxUnavailable: 0` and `minReadySeconds: 5`.

Wait for the initial rollout. Update the `nginx` container to `nginx:1.26` and observe both ReplicaSets. Wait for the rollout to finish and save the strategy type to `$HOME/strategy-type.txt`.

## Hint

The controller can request five replicas at once. A new Pod must stay ready for five seconds to count as available. This budget controls availability during the rollout. Requests can still fail.

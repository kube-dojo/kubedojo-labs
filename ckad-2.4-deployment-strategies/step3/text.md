# Switch a Service from blue to green

Create two Deployments in `strategies`, each with three replicas. Use container `nginx` and match the Pod labels in each Deployment selector.

| Deployment | Image | Labels |
| --- | --- | --- |
| `blue` | `nginx:1.25` | `app: demo`, `version: blue` |
| `green` | `nginx:1.26` | `app: demo`, `version: green` |

Wait for both rollouts. Expose `blue` as `demo-svc` on port 80. Check the ready backends, then patch the selector to `app: demo`, `version: green`. Leave both Deployments running. Verify that only green Pods are ready backends and save the selector version to `$HOME/active-version.txt`.

## Hint

Use `kubectl get endpointslices -n strategies -l kubernetes.io/service-name=demo-svc` and inspect the target references. The EndpointSlice controller needs time to reconcile the new selector.

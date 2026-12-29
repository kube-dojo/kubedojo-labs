# Compare image pull policies

Create two Pods in `images-lab`, each with one container named `nginx` using `nginx:alpine`.

- Set `pull-always` to `Always`.
- Set `pull-ifnotpresent` to `IfNotPresent`.

Wait for both Pods to be Ready. Save the policy of `pull-always` to `$HOME/pull-policy.txt`.

`Always` resolves the image reference on each launch. The runtime can still reuse cached layers. `IfNotPresent` uses a local image when available. The stored policy alone cannot tell you how many bytes the node downloaded.

## Hint

Use `kubectl run --dry-run=client -o yaml` to draft a Pod and set `imagePullPolicy` under the container.

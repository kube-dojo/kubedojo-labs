# Install a pinned chart

Check that `helm version` reports `v4.3.3`. Add the `bitnami` repository at `https://charts.bitnami.com/bitnami` and update its index. Inspect the defaults for `replicaCount` and `service.type` in `bitnami/nginx` version `25.2.22`.

Install release `web` in `helm-lab` with that chart version, two replicas and a `ClusterIP` Service. Wait for the `web-nginx` Deployment to finish rolling out. Check the release and the live objects.

## Hint

Use `helm show values bitnami/nginx --version 25.2.22`. Pass the same version to `helm install`, with `--set replicaCount=2 --set service.type=ClusterIP`.

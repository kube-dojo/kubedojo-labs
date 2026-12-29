# Upgrade and reuse values

Upgrade `web` in `helm-lab` to three replicas. Keep `bitnami/nginx` at version `25.2.22` and reuse the stored values so the Service stays `ClusterIP`.

Wait for `web-nginx` to finish rolling out. Check that the release has revision 2 and that Helm's stored values agree with the Deployment and Service.

## Hint

Use `helm upgrade` with `--reuse-values --set replicaCount=3`. Inspect the release with `helm get values web -n helm-lab`.

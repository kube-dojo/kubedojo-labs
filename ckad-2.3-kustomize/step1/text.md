# Build a base

In `$HOME/kustomize/base`, write `deployment.yaml`, `service.yaml` and a `kustomization.yaml` that lists both as resources.

- Deployment `web-app` has one replica, selector and Pod label `app: web`, and container `nginx` with image `nginx:1.25` and port 80. Use `envFrom` with a `configMapRef` named `app-config`.
- Service `web-app` selects `app: web` and exposes port 80.

Render the base with `kubectl kustomize` and save it to `$HOME/base-output.yaml`. Inspect the ConfigMap reference. The overlays will generate the ConfigMap.

## Hint

Set `resources: [deployment.yaml, service.yaml]` in the base kustomization.

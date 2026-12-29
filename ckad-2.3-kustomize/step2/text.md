# Render development and production overlays

Create `dev` and `prod` under `$HOME/kustomize/overlays`. In each `kustomization.yaml`, reference `../../base`, set the namespace and name prefix, use `images` to change the nginx tag and generate `app-config` with `configMapGenerator`.

| Overlay | Namespace | Prefix | Tag | Replicas | Literals |
| --- | --- | --- | --- | --- | --- |
| `dev` | `development` | `dev-` | `1.27-alpine` | 1 | `ENV=development`, `DEBUG=true` |
| `prod` | `production` | `prod-` | `1.27` | 3 | `ENV=production`, `DEBUG=false` |

Use a patch in production to change the replica count. Render both overlays into `$HOME/dev-output.yaml` and `$HOME/prod-output.yaml`. Check that each Deployment refers to its own generated ConfigMap with a hash suffix.

## Hint

Target `web-app` in the patch. Kustomize applies the name prefix after the patch.

# Observe an authenticated request refused by RBAC

Predict the HTTP status when `sa-reader` uses its projected token to list Pods in `sa-lab` before you grant any permissions.

```bash
kd-sa-http forbidden
```

The command runs curl inside the Pod with the mounted token and CA certificate and reads the request namespace from the mounted file. It passes only when curl exits 22 with HTTP 403 and the Kubernetes `Forbidden` response says that `system:serviceaccount:sa-lab:dojo-reader` cannot list Pods in `sa-lab`.

Why does the error name the ServiceAccount? A 401 points to authentication. A DNS, network, TLS or timeout error gives no authorization decision. A hosted cluster with different networking, Pod admission or default RBAC grants can return a different result. If the call already succeeds, check for a broader binding before proceeding.

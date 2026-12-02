# Inspect the projected files and token claims

List the mounted files and read the namespace. Keep the token itself out of terminal output and history.

```bash
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 ls -1 /var/run/secrets/kubernetes.io/serviceaccount/
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 cat /var/run/secrets/kubernetes.io/serviceaccount/namespace
```

Expect `ca.crt`, `namespace` and `token`, followed by `sa-lab` from the second command. Name the file used for TLS verification and the file used for authentication. If the projection is missing, check ServiceAccount admission and the Pod's automount settings.

Predict how many days away `exp` is, then read the claims.

```bash
kd-sa-claims
```

The command decodes only the JWT payload inside the Pod. It checks the subject and compares the bound Pod UID with the stored Pod's UID. It prints claim names, the audience and the time remaining on `exp` and `warnafter`. In the module's kind 1.37 cluster the audience is `https://kubernetes.default.svc.cluster.local`, `exp` is 364 or 365 days away and `warnafter` is about 12 to 60 minutes away. Other API servers can use different audiences or skip the extension, which gives the token an hour-long expiry and no `warnafter` claim. Older versions can omit some claims.

Explain why kubelet rotation follows the requested hour and what `warnafter` measures while `exp` is still in the future.

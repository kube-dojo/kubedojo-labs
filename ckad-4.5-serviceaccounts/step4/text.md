# Grant Pod reads and prove the same request succeeds

Create a Role named `pod-reader` in `sa-lab` with `get`, `list` and `watch` on Pods. Create a RoleBinding named `dojo-reader-pods` that binds the Role only to the `dojo-reader` ServiceAccount.

<details>
<summary>Hint</summary>

```bash
kubectl --request-timeout=10s -n sa-lab create role pod-reader --verb=get,list,watch --resource=pods
kubectl --request-timeout=10s -n sa-lab create rolebinding dojo-reader-pods --role=pod-reader --serviceaccount=sa-lab:dojo-reader
```

</details>

Wait for the authorization answer to become `yes`, then repeat the API list from inside `sa-reader`. Keep the same Pod and its projected credential.

```bash
kd-sa-can-i list-pods && kd-sa-http allowed
```

Expect `yes` and `HTTP 200`. The first command retries a real `no` for a bounded time while the authorizer sees the new binding. A timeout, an impersonation error or a different response fails. The second command validates TLS with the mounted CA and requires exit 0 and HTTP 200. Hosted authorization rules, impersonation permissions and Pod-to-Service connectivity can differ from kind 1.37.

Explain what changed between the two requests.

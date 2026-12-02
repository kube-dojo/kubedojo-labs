# Confirm the decisions with impersonation

Predict the answers for listing Pods and reading Secrets. Ask the API server which user and groups it sees when your terminal user impersonates `dojo-reader`, then check both permissions.

```bash
kubectl --request-timeout=10s -n sa-lab auth whoami --as=system:serviceaccount:sa-lab:dojo-reader
kd-sa-can-i list-pods
kd-sa-can-i get-secrets
```

On kind 1.37, `whoami` reports `system:serviceaccount:sa-lab:dojo-reader` with groups `system:serviceaccounts`, `system:serviceaccounts:sa-lab` and `system:authenticated`. The two `can-i` checks print `yes` and `no` respectively. The second helper accepts only a `kubectl auth can-i` exit of 1 with the answer `no`. An API transport or impersonation error fails the check. Impersonation requires permission, and cluster-wide bindings can affect both answers on the hosted cluster.

Match each result to the Role's rules and explain why Secret reads were not granted.

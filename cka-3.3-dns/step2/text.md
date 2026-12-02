## Step 2: Short, Qualified and Full Names, and Shadowing

Two namespaces each contain a Service named `web`. Read both ClusterIPs first:

```bash
WEB_IP=$(kubectl -n dns-lab get service web -o jsonpath='{.spec.clusterIP}') && echo "dns-lab web: $WEB_IP"
OTHER_IP=$(kubectl -n dns-other get service web -o jsonpath='{.spec.clusterIP}') && echo "dns-other web: $OTHER_IP"
```

### Your task

Resolve the `dns-lab` Service from the `client` Pod in three forms, then try a bare single-label query:

```bash
kubectl -n dns-lab exec client -- dig +short +search web
kubectl -n dns-lab exec client -- dig +short +search web.dns-lab
kubectl -n dns-lab exec client -- dig +short web.dns-lab.svc.cluster.local
kubectl -n dns-lab exec client -- dig +short web
kubectl -n dns-lab exec client -- curl -sS --max-time 3 http://web.dns-lab/hostname
```

Expected: the three lookups that use the search list or the full name each print the `dns-lab` ClusterIP. `web` matched the first search domain; `web.dns-lab` has one dot, fewer than `ndots:5`, so it was expanded through the search list until `web.dns-lab.svc.cluster.local` matched; the full name needed no expansion. `dig +short web` without `+search` prints nothing: `dig` asked for the single-label name `web.`, which nothing in the cluster answers. The `curl` line prints the name of one `web` Pod (`web-` and two generated suffixes): an application-style resolver reached the Service by its namespace-qualified name.

Now see same-name shadowing. From the client in `dns-lab`, compare what `web` and `web.dns-other` reach:

```bash
test "$(kubectl -n dns-lab exec client -- dig +short +search web)" = "$WEB_IP" && echo 'web resolves to the dns-lab Service'
test "$(kubectl -n dns-lab exec client -- dig +short +search web.dns-other)" = "$OTHER_IP" && echo 'web.dns-other resolves to the dns-other Service'
kubectl -n dns-lab exec client -- dig +short web.dns-other.svc.cluster.local
```

Expected: both `test` lines print their message, and the last lookup prints the `dns-other` ClusterIP. Same name, two Services: only the namespace in the name, or the caller's own namespace first in its search list, decides which one a client reaches. Keep this terminal; Step 4 uses `$WEB_IP` and `$OTHER_IP` again. If you lose them, run the first two lines of this step again.

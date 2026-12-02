## Step 6: Restore the Saved Corefile and Prove the Restore

Every Corefile change needs a rollback you have practised. You saved the original as `$HOME/Corefile.before` in Step 5.

### Your task

Put the saved Corefile back and prove it in the API:

```bash
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.before" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$HOME/Corefile.live"
diff "$HOME/Corefile.before" "$HOME/Corefile.live" && echo 'coredns ConfigMap matches the saved Corefile'
```

Expected: `configmap/coredns replaced`, no `diff` output, and `coredns ConfigMap matches the saved Corefile`.

The saved Corefile ran before your edit, so it is known to parse. That makes a restart the quick, safe way to put every replica back on it at once, instead of waiting for each replica's own reload, which can take more than two minutes:

```bash
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kd-coredns every legacy-api.internal '' 60
kd-coredns every web.dns-lab.svc.cluster.local "$WEB_IP" 30
```

Expected: `deployment.apps/coredns restarted` and `deployment "coredns" successfully rolled out`, so every replica is Ready again; then every replica answers `legacy-api.internal` with no address (the name now goes to the upstream resolvers, which answer that it does not exist) and still resolves the `web` Service. If the environment has no working upstream DNS, the first check reports `(no reply)` instead of `(no address)`: the restore can still be correct, so confirm it from the `diff` above and a fresh `Running configuration SHA512` line in `kubectl -n kube-system logs -l k8s-app=kube-dns --tail=5 --prefix`.

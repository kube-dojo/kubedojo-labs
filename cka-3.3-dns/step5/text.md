## Step 5: Change the Corefile and Prove Every Replica Serves It

You need `legacy-api.internal` to resolve to `10.0.5.100` for every Pod while ordinary Service names keep working. A `hosts` block solves that, but a Corefile change affects every Pod in the cluster, so treat it like an infrastructure change: save the current Corefile, change only the minimum lines, and verify both the new name and a known Service name.

### Your task

Save the live Corefile, write a copy with a four-line `hosts` block after the `ready` line, and check that `diff` shows exactly the added lines:

```bash
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$HOME/Corefile.before"
grep -qx ' *ready' "$HOME/Corefile.before" &&
  awk '{ print } /^ *ready$/ { print "    hosts {"; print "       10.0.5.100 legacy-api.internal"; print "       fallthrough"; print "    }" }' \
    "$HOME/Corefile.before" > "$HOME/Corefile.new"
diff "$HOME/Corefile.before" "$HOME/Corefile.new"
```

Expected: `diff` prints the four added lines (`hosts {`, `10.0.5.100 legacy-api.internal`, `fallthrough` and `}`) and nothing else, and exits 1 because the files differ.

The `fallthrough` line is not decorative. Without a zone, `hosts` is authoritative for every zone of its server block, here the root zone, and it runs before `kubernetes` (CoreDNS runs plugins in an order fixed at build time, not in Corefile order). Without `fallthrough`, an address lookup for any name missing from the `hosts` data, including every Service name, stops at `hosts` and gets `SERVFAIL`: a cluster-wide Service discovery outage.

Replace the ConfigMap with the new Corefile (`kubectl -n kube-system edit configmap coredns` does the same interactively):

```bash
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.new" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
```

Expected: `configmap/coredns replaced`. No restart is needed: the kubelet updates the mounted ConfigMap on its next sync of each Pod, and each CoreDNS Pod's `reload` plugin then picks the change up on its own timer. Both waits add up. The kubelet's periodic sync of a Pod comes every minute plus up to 30 seconds of jitter, and `reload` checks the file every 30 seconds plus or minus 7.5 seconds, so a replica can take more than two minutes to serve the change.

You do not have to wait for the periodic sync. Any change to a Pod object, an annotation included, makes the kubelet sync that Pod at once, and the sync rewrites its ConfigMap volume from the kubelet's own copy of the ConfigMap. That copy arrives through a separate watch, so a sync that runs a moment too early can still write the old Corefile. Annotate the CoreDNS Pods, wait for the first replica, and if none serves the change within a minute, annotate again with a new value. This restarts nothing; the `reload` plugin still does the reload. Its next check, at most 37.5 seconds after the new file is in the Pod, sees the change and starts a new server instance, which begins answering once its Kubernetes cache has synced. The per-replica probes below confirm when each replica serves the change.

**Every replica reloads on its own timer.** A lookup through the `kube-dns` Service is answered by whichever replica kube-proxy picks, so it can succeed while another replica still runs the old Corefile. Ask each replica by its own Pod IP instead:

```bash
for attempt in 1 2; do
  kubectl -n kube-system annotate pods -l k8s-app=kube-dns --overwrite corefile-changed-at="$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)"
  kd-coredns first legacy-api.internal 10.0.5.100 60 && break
done
kubectl -n kube-system annotate pods -l k8s-app=kube-dns --overwrite corefile-changed-at="$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)"
kd-coredns every legacy-api.internal 10.0.5.100 110
kd-coredns every web.dns-lab.svc.cluster.local "$WEB_IP" 30
kubectl -n kube-system logs -l k8s-app=kube-dns --tail=20 --prefix
```

Expected: one `pod/coredns-... annotated` line per CoreDNS Pod for each annotation. The first wait passes as soon as one replica answers `10.0.5.100`; its table often shows another replica still answering `(no address)`. That moment is exactly when a check through the Service could already pass. A replica serving the change also proves the kubelet now holds the new ConfigMap, so the second annotation gives every replica the new file. The second wait passes only when **all** replicas answer `10.0.5.100`, and the third proves Service names still resolve on every replica because of `fallthrough`. The logs show a `plugin/reload` line `Running configuration SHA512 = ...` in each CoreDNS Pod. If a wait reports `FAIL`, read those logs: `Corefile parse failed` or `Corefile changed but reload failed` means the old configuration is still running, so restore the saved Corefile with the next step.

<details>
<summary>Why not just restart CoreDNS?</summary>

`kubectl -n kube-system rollout restart deployment/coredns` makes every replica read the new Corefile at once, but a new container that reads a **broken** Corefile fails to start, while a running replica that fails to reload keeps serving the old one. Restart only a Corefile that at least one replica has already reloaded successfully, or one that ran before, as in the next step.

</details>

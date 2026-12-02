## Step 1: Read the Tiers, the Plugin and the Default-Allow Baseline

The setup created one Pod per tier and a Service in front of the database. Read them and record the Pod IPs, so you can test pod-to-pod paths without DNS:

```bash
kubectl -n netpol-lab get pods -L tier
kubectl -n netpol-lab get service database -o jsonpath='{.spec.selector.tier}{"\n"}'
BACKEND_IP=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}') &&
  DATABASE_IP=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}') &&
  [ -n "$BACKEND_IP" ] && [ -n "$DATABASE_IP" ] &&
  printf 'backend=%s database=%s\n' "$BACKEND_IP" "$DATABASE_IP"
```

Expected: three `Running` Pods, `1/1` ready, with `TIER` `frontend`, `backend` and `database`; the Service selects `database`; then one `backend=... database=...` line with two Pod IPs. Keep this terminal: later steps use `$BACKEND_IP` and `$DATABASE_IP`. If you lose it, run the last command again.

### Is the network plugin enforcing policy?

The API server stores a NetworkPolicy on any cluster; only the network plugin enforces it. Before any selector question, look for evidence that the plugin enforces policy. List the node-level DaemonSets to see which plugin runs here; if it is kind's kindnet, read its log for the one startup failure it names:

```bash
kubectl -n kube-system get daemonsets
if kubectl -n kube-system get daemonset kindnet >/dev/null 2>&1; then
  if logs=$(kubectl -n kube-system logs daemonset/kindnet); then
    grep -i 'skipping network policies' <<<"$logs" ||
      echo 'No "skipping network policies" line in the kindnet log.'
  else
    echo 'Could not read the kindnet logs; fix that before you trust any policy result.' >&2
  fi
else
  echo 'This cluster does not run kindnet; step 2 proves whether its plugin enforces NetworkPolicy.'
fi
```

Expected on the module's kind cluster: a `kindnet` DaemonSet with one desired and one ready Pod, and `No "skipping network policies" line in the kindnet log.` A `skipping network policies` line would mean kindnet could not create its policy controller and filters nothing. On another plugin, the list shows its DaemonSet instead (for example a Calico, Cilium or Flannel one), and its documentation says whether and how it enforces NetworkPolicy; a Flannel-only cluster enforces none.

A log line, or its absence, is a hint, never proof. The proof is step 2: a path that works now and fails after a deny-all policy, while a positive control shows the destination is still up.

### The default-allow baseline

No policy exists yet, so every Pod is non-isolated in both directions. Prove the baseline from each tier, including a DNS lookup of the database Service from the backend:

```bash
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds database wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
kd-dns succeeds backend database.netpol-lab.svc.cluster.local
```

Expected: five `PASS succeeds: ...` lines. The baseline also proves that `wget`, `nslookup` and `timeout` exist in the image. That is what makes every later `fails` result meaningful: the same command succeeded here, so a later failure, next to a positive control showing the destination is up, comes from a policy. If a baseline check fails now, fix the Pod or cluster networking first: do not debug NetworkPolicy on a broken flat network.

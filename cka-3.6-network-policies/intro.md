## Network Policies: Enforcement, Default Deny, Tier Allows and Egress with DNS

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [Network Policies module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.6-network-policies/).

You move a small three-tier namespace from default Kubernetes reachability to explicit tier-to-tier access, then lock down one tier's egress. Every transition is proven with traffic: a blocked connection counts only when a positive control in the same check shows the destination is still up.

### What the setup created

- The namespace `netpol-lab`. Every command names it with `-n netpol-lab`.
- Three Pods, `frontend`, `backend` and `database`, labelled `tier=frontend`, `tier=backend` and `tier=database`. Each runs `nginx:1.30-alpine`: nginx serves HTTP on port 80, and the image's Alpine base ships BusyBox `wget`, `nslookup` and `timeout`, so every Pod is both a server and a test client.
- The Service `database` (port 80), selecting `tier=database`, so the backend can find the database by name.
- Three helpers in `/usr/local/bin`:
  - `kd-expect succeeds|fails <pod> <command...>` runs the command inside the Pod under a 4-second `timeout` and passes only when `kubectl exec` itself exits 0 and the Pod reports the expected outcome. The Pod prints `succeeds` or `fails` from the command's exit status, so a wrong Pod name or an unreachable API server can never pass as `fails`. If `timeout` or the command is missing, the Pod prints `missing-tool`, which matches neither.
  - `kd-dns succeeds|fails <pod> <name>` does the same for a DNS lookup with `nslookup`. BusyBox `nslookup`'s exit status is not a reliable success signal, so the Pod judges the answer: `succeeds` when an IPv4 address came back.
  - `kd-wait <check>` repeats a `kd-expect` or `kd-dns` check every 2 seconds for about 30 seconds, because the network plugin applies a policy change after `kubectl apply` returns.

Every check prints `PASS ...` or `FAIL: ...`. Any `FAIL:` line means the cluster disagrees with the expected result: stop and explain it before you continue.

### About the cluster

The module runs on Kubernetes 1.37 in kind, whose default network plugin, kindnet, enforces NetworkPolicy. Killercoda chooses this environment's version and network plugin; `kubectl version` shows the version, and step 1 shows which plugin runs here. The API server accepts NetworkPolicy objects on every cluster, but only the network plugin enforces them. Step 2 is the proof: if a connection still succeeds after the deny-all policy while its positive control works, the plugin here does not enforce NetworkPolicy, and the step says so rather than pretending.

`kubectl` is configured, and `k` is an alias for it. Allow about **35 minutes**.

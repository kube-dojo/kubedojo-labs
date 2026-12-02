## Cluster Networking Data Path: a Packet Trace Challenge

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [Cluster Networking Data Path module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.8-cluster-networking-data-path/).

You trace one request from a client Pod in the order the module teaches: DNS, Service selection through EndpointSlices, direct endpoint reachability, the node's Service translation, a packet capture and the conntrack entry. Then you break the path with a NetworkPolicy and prove both the break and the restore with traffic, not with a status message.

### What the setup created

- The namespace `trace-lab`. Every command names it with `-n trace-lab`.
- The Deployment `trace-backend`: two `nginx:1.30` replicas labelled `app=trace-backend`, which answer HTTP `200` on port 80, behind the ClusterIP Service `trace-svc` on port 80.
- The Pod `client`, running `nicolaka/netshoot:v0.17`: it bundles `curl`, `dig`, `tcpdump` and `conntrack`, so no step installs packages.
- The Pod `control`, another `nginx:1.30` Pod labelled `app=control`. Step 7's policy does not select it, so it answers while the backend is blocked and proves that a timeout comes from the policy, not from a broken client.
- Five helpers in `/usr/local/bin`. Each prints a `PASS ...` line or a `FAIL: ...` line; any `FAIL:` means the cluster disagrees with the expected result, so stop and explain it before you continue:
  - `kd-http ok|timeout <url>` runs `curl` with a 5-second limit in `client`. `ok` needs exit 0 and HTTP `200`; `timeout` needs `curl`'s timeout exit status 28 and the status `000` it prints when no response arrived. `kubectl exec` returns the remote command's exit status, and a failure of `kubectl` itself exits 1, so it can never pass as a timeout.
  - `kd-wait-http ok|timeout <url>` repeats that check every 2 seconds, up to ten times, for changes a controller applies after your command returns.
  - `kd-dns <name> <address>` runs `dig` in `client` and passes only when `dig` exits 0 and prints exactly the expected address.
  - `kd-wait-log <pod> <text>` waits up to about a minute for a Pod's log to contain the text; a failed `kubectl logs` counts as "not yet".
  - `kd-dnat <namespace>/<service>` reads the node's Service translation for the proxy mode this node actually runs and compares its DNAT targets with the Service's ready EndpointSlice addresses (Step 4).

### About the cluster

The module runs its exercise on a kind v0.33.0 cluster with Kubernetes 1.37, where kindnet is the network plugin, kube-proxy runs in `iptables` mode, the Pod range is `10.244.0.0/16` and the Service range `10.96.0.0/16`, and the node image ships `iptables`, `nft` and `conntrack` but not `tcpdump`. Killercoda chooses this environment's Kubernetes version, network plugin, kube-proxy mode, address ranges and node tools, and this lab does not assume them: every step reads them from the cluster or the node first, and says where the module's kind values can differ. `kubectl version` shows the version.

Node-level commands (`iptables-save`, `nft`, `conntrack`) run on the node in this terminal and need root, so they are written with `sudo`.

`kubectl` is configured, and `k` is an alias for it. Allow about **40 minutes**.

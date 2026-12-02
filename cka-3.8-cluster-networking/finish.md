## Lab Complete

You traced one request through every layer of the cluster data path and proved each layer with evidence.

### What you practised

- DNS before transport: the Pod's resolver file, the `kube-dns` Service, and a short name and a trailing-dot name resolving to the ClusterIP. A lookup proves nothing about the connection.
- Service selection from the EndpointSlices kube-proxy reads, with the deprecated Endpoints view as a compatibility glance only.
- Service access versus direct endpoint access, and which layer each failure pattern points to.
- Reading the node's tools and the kube-proxy mode first, then the Service translation: one DNAT target per ready endpoint.
- A packet capture showing the same connection before DNAT (to the ClusterIP) and after it (to a Pod IP).
- A conntrack entry and its original and reply halves.
- A NetworkPolicy that cut the backend off, proven by timeouts beside a control that still answered, with DNS and the EndpointSlice unchanged; and the restore, proven by traffic.

The troubleshooting order: DNS, Service selection, direct endpoint reachability, policy or network plugin, then node-level state.

### Optional: check your mental model

These are not checked. Decide before you read the answer in the module's **Check Your Mental Model** section.

1. **kube-proxy userspace-proxies every Service packet.** Which evidence from Steps 4 and 5 contradicts that?
2. **If conntrack drops the mapping, the client always receives a clean refusal.** What else could the client see?
3. **The Pod range and the Service range are the same address pool.** Where did you see the two addresses side by side, and is the ClusterIP assigned to any interface?
4. **A DNS failure means the network plugin is down.** Which two checks from Steps 1 and 3 separate a resolver problem from a path that never needed a name?

### Next steps

- **Next lab**: [Volumes — emptyDir, hostPath & Projected](https://killercoda.com/kubedojo/scenario/cka-4.1-volumes)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.8-cluster-networking-data-path/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)

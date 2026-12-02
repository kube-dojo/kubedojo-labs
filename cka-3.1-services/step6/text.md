## Step 6: internalTrafficPolicy Local, Then Restore It

`internalTrafficPolicy: Local` is a requirement, not a preference: kube-proxy sends in-cluster traffic for the Service only to ready endpoints on the client's own node.

Make the `web` Service local-only and call it:

```bash
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Local"}}'
kubectl -n services-lab get svc web -o jsonpath='int={.spec.internalTrafficPolicy}{"\n"}'
kubectl -n services-lab get pods -o wide
kd-title http://web
```

Expected: `service/web patched`, `int=Local`, a Pod list in which `client` and both `web` Pods run on the same node, and the nginx title.

This cluster has one node, so the client always has a local endpoint and the request succeeds. On the module's two-node cluster, a client on the node that runs no `web` Pod prints `wget: download timed out` after about 3 seconds: kube-proxy **drops** in-cluster traffic for a `Local` Service on a node without a local ready endpoint. A drop shows up as a timeout, not as the refusal you saw in Step 2 for a Service with no endpoints at all. The EndpointSlice never changes and DNS still resolves, so this failure is only visible when you compare clients on different nodes.

### Your task

Restore the default policy and verify the restore:

```bash
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'
kubectl -n services-lab get svc web -o jsonpath='int={.spec.internalTrafficPolicy}{"\n"}'
kd-title http://web
```

Expected: `service/web patched`, `int=Cluster` and the nginx title.

<details>
<summary>Locality with a fallback</summary>

If you need locality without losing clients on other nodes, `trafficDistribution: PreferSameNode` sends traffic to a local endpoint when one exists and to another node's endpoint otherwise.

</details>

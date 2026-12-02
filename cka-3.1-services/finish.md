## Lab Complete

You exposed one workload through every Service type and proved each layer with evidence.

### What you practised

- A ClusterIP whose `targetPort` is a container port **name**, and the EndpointSlice, ServiceCIDR and IPAddress objects behind it.
- Diagnosing a Service with no endpoints from its selector and empty EndpointSlice, and repairing it in place; an empty Service is **refused**.
- A NodePort moved to a fixed port in the static band, reached through the node address.
- Headless DNS (one answer per ready Pod) versus a normal Service (one ClusterIP), and ExternalName as a CNAME alias.
- `internalTrafficPolicy: Local`: with no local endpoint, traffic is **dropped** and the client times out; you restored `Cluster`.
- A LoadBalancer that stays `<pending>` without a load-balancer controller.

### Optional challenge: scale, count and switch type

Without looking at the module's solution, in `services-lab`:

1. Create a Deployment `challenge-app` (`nginx:1.30`, 3 replicas, container port 80) and expose it as a ClusterIP Service on port 80.
2. Prove it has 3 ready endpoints (`kd-wait-ready challenge-app 3`), scale it to 5 and prove 5.
3. Switch the Service to NodePort without deleting it and read the assigned `nodePort`. Changing `type` in place keeps the ClusterIP; recreating the Service would allocate a new one.
4. Delete the Deployment and the Service.

The challenge is not checked, because its final state is the same as never starting it.

### Next steps

- **Next lab**: [EndpointSlices](https://killercoda.com/kubedojo/scenario/cka-3.2-endpoints)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.1-services/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)

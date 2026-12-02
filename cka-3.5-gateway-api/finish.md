## Lab Complete

You installed a real Gateway API controller and proved every link from status and from live requests.

### What you practised

- Reading which Gateway API release, channel and kinds a cluster serves (`api-resources`, CRD annotations) before writing manifests, and installing a controller from a release file you checked against its published digest.
- Why a GatewayClass stays `Unknown` (no controller claims its `controllerName`) and why a Gateway reports `Programmed=False` with `AddressNotAssigned` (it asked for a load balancer the cluster cannot give), and fixing the second with `infrastructure.parametersRef`.
- Diagnosing `NotAllowedByListeners` from route status and fixing it on the route's namespace, not on the Gateway.
- Path and header matches, and which rule wins: a header match beats the same path without one, and `PathPrefix /api` does not match `/apiary`.
- A weighted split as a routing decision, without touching replica counts, and why a run need not show exactly 80 and 20.
- `RefNotPermitted` and the `500` it causes, fixed with a ReferenceGrant in the namespace that owns the Service.

### Optional drills

Two of the module's practice drills, unchecked. Drill 2 changes `canary`, so restore it before you check step 4 again.

1. Host-based routing: a route `docs` for `docs.example.com` to `web`, proved with `kd-http 'web [200]' docs.example.com /`.
2. Shift `canary` to 50 to 50 with `kubectl edit httproute canary -n team-a` and count again; restore 80 to 20.

### Clean up (optional)

The environment is discarded when you leave. To remove the lab objects yourself: `kubectl delete namespace team-a team-b infra`, `kubectl delete gatewayclass eg`, then `kubectl delete -f ~/envoy-gateway-v1.10.0-install.yaml`.

### Next steps

- **Next lab**: [Network Policies](https://killercoda.com/kubedojo/scenario/cka-3.6-network-policies)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.5-gateway-api/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)

## Step 5: Cross a Namespace Boundary With a ReferenceGrant

`team-b` owns a shared backend, `catalog` (setup created it). Point a `team-a` route at it, first without `team-b`'s consent. Predict which condition reports the problem, and what a request gets.

```bash
kubectl apply -n team-a -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: catalog
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - catalog.example.com
  rules:
  - backendRefs:
    - name: catalog
      namespace: team-b
      port: 80
EOF
kd-route team-a catalog Accepted True Accepted
kd-route team-a catalog ResolvedRefs False RefNotPermitted
kubectl get httproute catalog -n team-a -o jsonpath='{.status.parents[0].conditions[?(@.type=="ResolvedRefs")].message}{"\n"}'
kd-http ' [500]' catalog.example.com / -o /dev/null
```

Expected: `httproute.gateway.networking.k8s.io/catalog created`. The route is accepted by its parent, because `team-a` may attach to the listener, but `PASS team-a/catalog ResolvedRefs: False RefNotPermitted` shows the backend was refused. The message reads `Failed to process route rule 0 backendRef 0: Backend ref to Service team-b/catalog not permitted by any ReferenceGrant.` The request gets `500`: Gateway API requires a 500 for traffic sent to an invalid backend reference, and the controller never used `team-b`'s Service.

### Your task

Grant the consent where it belongs, in the namespace that owns the Service, for exactly one Service:

```bash
kubectl apply -n team-b -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: ReferenceGrant
metadata:
  name: team-a-routes-to-catalog
spec:
  from:
  - group: gateway.networking.k8s.io
    kind: HTTPRoute
    namespace: team-a
  to:
  - group: ""
    kind: Service
    name: catalog
EOF
kd-route team-a catalog ResolvedRefs True ResolvedRefs
kd-http 'catalog [200]' catalog.example.com /
kubectl get gateway web-gw -n infra -o jsonpath='{.status.listeners[0].attachedRoutes}{"\n"}'
```

Expected: `referencegrant.gateway.networking.k8s.io/team-a-routes-to-catalog created`, then `PASS team-a/catalog ResolvedRefs: True ResolvedRefs` and `PASS catalog.example.com /: catalog [200]`. The grant lives in `team-b`, the namespace that owns the Service, and names exactly one Service; without `name`, it would allow every Service in `team-b`. A grant in `team-a` would change nothing: the route's own namespace cannot consent for another. The last command prints `3`: `shop`, `canary` and `catalog` are attached to the `http` listener.

The check passes when a ReferenceGrant in `team-b` lets HTTPRoutes from `team-a` reference the Service `catalog`, route `catalog` reports `ResolvedRefs=True`, and a request for `catalog.example.com` through the Gateway gets `catalog [200]`.

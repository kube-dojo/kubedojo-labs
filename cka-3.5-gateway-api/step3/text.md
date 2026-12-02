## Step 3: Attach a Route, Then Prove Path and Header Matches

The application team owns `team-a`, its backends `web`, `api-v1` and `api-v2`, and the `client` Pod (setup created them). Attach an HTTPRoute to the platform team's Gateway before `team-a` is allowed to, and read the refusal. Predict which condition reports it and with which reason.

```bash
kubectl apply -n team-a -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - shop.example.com
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /api
      headers:
      - name: X-Version
        value: v2
    backendRefs:
    - name: api-v2
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /api
    backendRefs:
    - name: api-v1
      port: 80
  - backendRefs:
    - name: web
      port: 80
EOF
kd-route team-a shop Accepted False NotAllowedByListeners
kubectl get httproute shop -n team-a -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].message}{"\n"}'
```

Expected: `httproute.gateway.networking.k8s.io/shop created`, then `PASS team-a/shop Accepted: False NotAllowedByListeners` and the message `No listeners included by this parent ref allowed this attachment.`. The parent reference is right, but the listener's selector does not admit `team-a` yet. Route status lives on the route, per parent: the Gateway's own status stays `Programmed`.

### Your task

Admit `team-a` to the listener, then prove each match with a live request through the Gateway:

```bash
kubectl label namespace team-a gateway-access=true
kd-route team-a shop Accepted True Accepted
kd-route team-a shop ResolvedRefs True ResolvedRefs
kd-http 'api-v1 [200]' shop.example.com /api/orders
kd-http 'api-v2 [200]' shop.example.com /api/orders -H 'X-Version: v2'
kd-http 'web [200]' shop.example.com /
kd-http 'web [200]' shop.example.com /apiary
kd-http ' [404]' unknown.example.com / -o /dev/null
```

Expected: `namespace/team-a labeled`; the controller re-evaluates the route on its own, so the next two lines print `PASS team-a/shop Accepted: True Accepted` and `PASS team-a/shop ResolvedRefs: True ResolvedRefs`. Then five `PASS` lines:

- `/api/orders` reaches `api-v1`; the same path with `X-Version: v2` reaches `api-v2`, because both rules match the path and the rule with a header match takes precedence.
- `/` falls through to the last rule, whose omitted `matches` means `PathPrefix /`.
- `/apiary` also reaches `web`, not an API backend, because `PathPrefix /api` matches whole path elements.
- A host that no attached route names gets `404` from the Gateway with an empty body; `-o /dev/null` discards the body, so only the space and the status code remain.

The check passes when `team-a` carries `gateway-access=true`, route `shop` is accepted with resolved references, and requests through the Gateway reach `api-v1`, `api-v2` (with the header), `web` and `web` for the four `shop.example.com` paths above.

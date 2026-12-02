## Step 4: Split Traffic by Weight

Send one hostname's traffic to two backends at 80 to 20 without touching either Deployment. Before you run it, predict how many of 100 requests reach `api-v2`, and whether every run gives the same number.

### Your task

```bash
kubectl apply -n team-a -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: canary
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - canary.example.com
  rules:
  - backendRefs:
    - name: api-v1
      port: 80
      weight: 80
    - name: api-v2
      port: 80
      weight: 20
EOF
kd-route team-a canary Accepted True Accepted
kd-http 'api-v1 [200]' canary.example.com /
ADDR=$(kubectl get gateway web-gw -n infra -o jsonpath='{.status.addresses[0].value}') && echo "ADDR=$ADDR"
SPLIT=$(kubectl exec client -n team-a -- sh -c 'for i in $(seq 1 100); do curl -fsS --max-time 5 -H "Host: canary.example.com" "http://$0/" || exit 1; echo; done' "$ADDR") && sort <<<"$SPLIT" | uniq -c
```

Expected: `httproute.gateway.networking.k8s.io/canary created`, `PASS team-a/canary Accepted: True Accepted`, and a `PASS` line once the route serves traffic: each attempt has an 80 percent chance of reaching `api-v1`, so the retry loop passes within a few attempts. `ADDR=` prints the Gateway's address. The last command prints two counted lines, `api-v1` and `api-v2`, adding up to 100.

Envoy picks a backend per request with probability weight divided by the weight total, so `api-v2` gets about 20 of 100 requests: most runs fall roughly between 10 and 30, and no run is guaranteed to show exactly 80 and 20. If the last command prints nothing, one request failed and the loop stopped: read the `curl` error it printed. Each Deployment still has one replica: the split is a routing decision, not a capacity decision. `team-a` is already admitted, so this route attaches at once.

The check passes when route `canary` is accepted, sends `canary.example.com` only to `api-v1` and `api-v2` with weights in the ratio 80 to 20, and 100 requests through the Gateway all succeed and reach both backends and nothing else.

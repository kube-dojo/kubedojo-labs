## Step 2: Verify Service Selection Through EndpointSlices

Now check whether the Service has ready endpoints, from the API kube-proxy reads. The number of ready endpoints should match the number of ready backend Pods, not merely the number of created replicas.

```bash
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{" ready="}{.conditions.ready}{" "}{.targetRef.name}{"\n"}{end}'
kubectl -n trace-lab get pods -l app=trace-backend -o wide
EP_IP=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc -o jsonpath='{.items[0].endpoints[0].addresses[0]}') && [ -n "$EP_IP" ] && echo "endpoint for direct tests: $EP_IP"
kubectl -n trace-lab get endpoints trace-svc
```

Expected:

- One EndpointSlice named `trace-svc-<suffix>` with `ADDRESSTYPE` `IPv4`, `PORTS` `80` and `ENDPOINTS` listing two Pod IPs.
- Two lines of the form `<Pod IP> ready=true trace-backend-<hash>-<suffix>`, matching the two Pods and their IPs in the `get pods` table (`10.244.0.x` on the module's kind cluster; your cluster's Pod range can differ).
- `endpoint for direct tests:` and one of those Pod IPs.
- `get endpoints` prints `Warning: v1 Endpoints is deprecated in v1.33+; use discovery.k8s.io/v1 EndpointSlice` (on a cluster older than 1.33 there is no warning), then one row `trace-svc` with the same two addresses as `<ip>:80`. That view is a compatibility glance only; kube-proxy and CoreDNS read the EndpointSlices.

Later steps use `$EP_IP`. If you lose the terminal, run the `EP_IP=` line again.

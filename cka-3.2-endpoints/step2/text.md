## Step 2: Readiness, publishNotReadyAddresses and the Restore

Take one Pod out of service by failing its readiness probe. Before you run it, predict which of the three conditions change for that Pod and whether its address stays in the slice.

```bash
POD=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].metadata.name}') && [ -n "$POD" ] && echo "$POD"
READY="{.items[*].endpoints[?(@.targetRef.name==\"$POD\")].conditions.ready}"
SERVING="{.items[*].endpoints[?(@.targetRef.name==\"$POD\")].conditions.serving}"
kubectl -n endpoints-lab exec "$POD" -- touch /tmp/drain
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"
kubectl -n endpoints-lab get pod "$POD"
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready} serving={.conditions.serving} terminating={.conditions.terminating}{"\n"}{end}'
kd-wait 2 kd-count kubectl -n endpoints-lab get endpoints web -o jsonpath='{.subsets[*].addresses[*].ip}'
kubectl -n endpoints-lab get endpoints web
```

Expected: the name of one `web-...` Pod, then `PASS: false`. `get pod` shows `READY` `0/1` with `STATUS` `Running` and no restarts: a readiness failure never restarts a container. The drained Pod's line reads `ready=false serving=false terminating=false` and the other two still read `ready=true serving=true terminating=false`, so the address is still in the slice, only excluded from routing. `PASS: 2` follows once the Endpoints controller has moved the Pod to the legacy object's not-ready list, and `get endpoints` lists only two addresses, because its `ENDPOINTS` column shows ready addresses only.

Now see what `publishNotReadyAddresses` does:

```bash
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":true}}'
kd-wait true kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$SERVING{\"\n\"}"
```

Expected: `service/web patched`, `PASS: true`, then `false`. The controller now marks the drained endpoint `ready` although `serving` still reports the failing probe, so kube-proxy would send it traffic. That is why the field belongs on peer-discovery Services, such as a StatefulSet's headless Service, and not on a client-facing one.

### Your task

Undo both changes and prove that all three endpoints are ready again:

```bash
kubectl -n endpoints-lab patch service web --type=merge -p '{"spec":{"publishNotReadyAddresses":false}}'
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web -o jsonpath="$READY"
kubectl -n endpoints-lab exec "$POD" -- rm /tmp/drain
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
```

Expected: `service/web patched`, `PASS: false` (the drained Pod is excluded again), then `PASS: true true true`. Keep this terminal: later steps use `$POD`. If you lose it, run the first line of this step again.

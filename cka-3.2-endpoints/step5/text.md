## Step 5: The Legacy Manual Endpoints Path

Older guides back a selectorless Service with a hand-written v1 Endpoints object. That still works, but through a translation: the EndpointSlice mirroring controller copies the Endpoints object into an EndpointSlice, and kube-proxy routes from the mirrored slice, never from the Endpoints object. Prefer a manual EndpointSlice, as in Step 4, for new work.

### Your task

Create a selectorless Service `legacy-web` with one port named `http` on 80, and an Endpoints object `legacy-web` that lists the same Pod IP (`$IP` from Step 4) on port `http` 80. Then watch the mirroring controller translate it:

```bash
kubectl -n endpoints-lab apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: legacy-web
spec:
  ports:
  - name: http
    port: 80
---
apiVersion: v1
kind: Endpoints
metadata:
  name: legacy-web
subsets:
- addresses:
  - ip: "$IP"
  ports:
  - name: http
    port: 80
EOF
kd-wait endpointslicemirroring-controller.k8s.io kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=legacy-web \
  -o jsonpath='{.items[*].metadata.labels.endpointslice\.kubernetes\.io/managed-by}'
kd-wait '<title>Welcome to nginx!</title>' kd-title legacy-web
```

Expected: `service/legacy-web created`, the deprecation warning, and `endpoints/legacy-web created`; then `PASS: endpointslicemirroring-controller.k8s.io` once the mirroring controller has written a slice for the Endpoints object, and `PASS: <title>Welcome to nginx!</title>`. Compare the two `managed-by` values you have now seen: `staff` for your own slice, the mirroring controller's name for the translated one.

<details>
<summary>When mirroring does not happen</summary>

The controller skips Endpoints objects labelled `endpointslice.kubernetes.io/skip-mirror: "true"`, Endpoints whose Service has a selector (the EndpointSlice controller already manages those), and Endpoints without a matching Service. It mirrors at most 1000 addresses per subset.

</details>

## Lab Complete

You built the endpoint chain and broke each link the module describes.

### What you practised

- Reading a Service's EndpointSlices by the `kubernetes.io/service-name` label and explaining `managed-by`, address type, port and the `ready`, `serving` and `terminating` conditions, beside the deprecated Endpoints view and its warning.
- A failing readiness probe keeps the address in the slice but marks it `ready=false serving=false`; `publishNotReadyAddresses` forces `ready=true` while `serving` still tells the truth. You restored both.
- Diagnosing an empty slice from the Service selector and the Pod labels, and fixing the selector in place.
- Backing a selectorless Service with your own EndpointSlice (`managed-by: staff`), and recognising the legacy Endpoints path and its mirrored slice.
- Headless DNS answers follow endpoint readiness.

### Optional challenge: model an external database

Without looking at the module's solution, create a selectorless Service `payments-db` with a port named `postgres` on 5432, backed by one EndpointSlice `payments-db-1` managed by `staff` that lists `192.0.2.10` as ready and `192.0.2.11` as not ready. These are documentation-range addresses, so prove the configuration from the API:

```bash
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=payments-db \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} ready={.conditions.ready}{"\n"}{end}'
```

You should see `192.0.2.10 ready=true` and `192.0.2.11 ready=false`. Had you omitted the second endpoint's `conditions`, it would read `ready=` and kube-proxy would treat it as ready. The challenge is not checked.

### Next steps

- **Next lab**: [CoreDNS and Service Discovery](https://killercoda.com/kubedojo/scenario/cka-3.3-dns)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.2-endpoints/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)

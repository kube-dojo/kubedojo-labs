## Step 1: Build the Chain and Read Both Views

Look at the readiness probe the `web` Pods carry:

```bash
kubectl -n endpoints-lab get deployment web -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.exec.command}{"\n"}'
```

You should see `["sh","-c","test ! -e /tmp/drain"]`.

### Your task

Expose the `web` Deployment as a Service named `web` on port **80**:

```bash
kubectl -n endpoints-lab expose deployment web --port=80
```

Now read the endpoint chain. Two separate controllers write two views of it: the EndpointSlice controller writes the slices, and the Endpoints controller writes the deprecated legacy object. Neither read proves the other.

```bash
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
kd-wait 3 kd-count kubectl -n endpoints-lab get endpoints web -o jsonpath='{.subsets[*].addresses[*].ip}'
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*]}{.metadata.labels.endpointslice\.kubernetes\.io/managed-by} {.addressType} {.ports[*].port}{"\n"}{end}'
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready} serving={.conditions.serving} terminating={.conditions.terminating} zone={.zone}{"\n"}{end}'
kubectl -n endpoints-lab get endpoints web
kd-wait '<title>Welcome to nginx!</title>' kd-title web
```

Expected:

- `service/web exposed`, then `PASS: true true true` once the slice exists, and `PASS: 3` once the legacy object lists three addresses.
- One slice `web-<suffix>` with `ADDRESSTYPE` `IPv4`, `PORTS` `80` and three Pod IPs.
- `endpointslice-controller.k8s.io IPv4 80`: the built-in controller made this slice. The `kubernetes.io/service-name` label ties it to the Service.
- Three lines `web-<hash>-<suffix> ready=true serving=true terminating=false zone=`. The zone is empty when the node carries no `topology.kubernetes.io/zone` label, so no topology hints could be computed here.
- `Warning: v1 Endpoints is deprecated in v1.33+; use discovery.k8s.io/v1 EndpointSlice`, then a row `web` with the same three addresses as `<ip>:80`. The deprecated API is still served, and the control plane still maintains it for every Service with a selector.
- `PASS: <title>Welcome to nginx!</title>`.

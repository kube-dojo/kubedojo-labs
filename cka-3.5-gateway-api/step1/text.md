## Step 1: Read What the Cluster Has, Then Install a Controller

Before you write a single manifest, find out which Gateway API, if any, the cluster serves. Predict the result on a cluster that has never had a Gateway API controller.

```bash
kubectl api-resources --api-group=gateway.networking.k8s.io
kubectl get crd gateways.gateway.networking.k8s.io
kubectl get gatewayclass
```

Expected on the module's kind cluster: `api-resources` prints at most its header line, the second command fails with `Error from server (NotFound): customresourcedefinitions.apiextensions.k8s.io "gateways.gateway.networking.k8s.io" not found`, and the third fails with `error: the server doesn't have a resource type "gatewayclass"`. Gateway API is not built into Kubernetes: its kinds are CustomResourceDefinitions that someone installs, usually together with a controller.

This environment may differ. If the CRD exists, read where it came from before you continue:

```text
kubectl get crd gateways.gateway.networking.k8s.io -o jsonpath='{.metadata.annotations}{"\n"}'
```

The `gateway.networking.k8s.io/bundle-version` and `gateway.networking.k8s.io/channel` annotations name the Gateway API release and channel. The install below replaces them with the release Envoy Gateway was built against. On a real platform you would stop and decide that deliberately; in this disposable lab you may continue. If the apply then reports field-manager conflicts, another tool owns those CRDs: run the same apply with `--force-conflicts` added. If it reports a refusal from the `safe-upgrades.gateway.networking.k8s.io` policy, the cluster's own Gateway API guard forbids changing the channel or the release under it: read its message, and do the rest of this lab on a cluster without Gateway API.

### Your task

Download the Envoy Gateway `v1.10.0` release file, check it against the SHA-256 digest GitHub records for that release asset, and install it. Server-side apply is required: the Experimental-channel CRDs are too large for the annotation that client-side apply writes.

```bash
curl -fsSL --max-time 60 -o ~/envoy-gateway-v1.10.0-install.yaml https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
echo "f87f4d59b983aa760da52a2a0002c612028106fe69beefdf3d30cfb03905944e  $HOME/envoy-gateway-v1.10.0-install.yaml" | sha256sum --check --strict
kubectl apply --server-side -f ~/envoy-gateway-v1.10.0-install.yaml
kubectl -n envoy-gateway-system wait deployment/envoy-gateway --for=condition=Available --timeout=110s
```

Expected: the checksum line ends in `: OK`; if it does not, do not apply the file. The apply prints one `serverside-applied` line per object, among them the Gateway API CRDs, Envoy Gateway's own CRDs such as `envoyproxies.gateway.envoyproxy.io`, the `envoy-gateway-system` namespace, and the `safe-upgrades.gateway.networking.k8s.io` ValidatingAdmissionPolicy. The wait prints `deployment.apps/envoy-gateway condition met` once the controller is available; while its image is pulled this can take a minute, and if the wait times out, run it again.

Now read what the install brought:

```bash
kubectl api-resources --api-group=gateway.networking.k8s.io
kubectl get crd gateways.gateway.networking.k8s.io httproutes.gateway.networking.k8s.io referencegrants.gateway.networking.k8s.io \
  -o 'custom-columns=CRD:.metadata.name,RELEASE:.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version,CHANNEL:.metadata.annotations.gateway\.networking\.k8s\.io/channel'
```

Expected: ten kinds in the `gateway.networking.k8s.io/v1` API version, among them `gatewayclasses` (`gc`), `gateways` (`gtw`), `httproutes`, `grpcroutes`, `referencegrants` (`refgrant`), `tlsroutes`, `tcproutes`, `udproutes` and `listenersets` (`lset`). The table shows `v1.6.1` and `experimental` for all three CRDs: this controller release bundles the Experimental channel of the Gateway API release it was built against. On a production platform you would choose the channel deliberately and follow the controller's documentation for clusters whose CRDs are managed separately.

The check passes when the Gateway API CRDs are established and the `envoy-gateway` Deployment runs `envoyproxy/gateway:v1.10.0` with at least one ready replica.

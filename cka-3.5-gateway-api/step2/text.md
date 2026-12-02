## Step 2: Accept a GatewayClass and Program a Gateway

Create the class Envoy Gateway owns and, for contrast, a class nobody owns. Predict the `ACCEPTED` column for each before you read it.

```bash
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: eg
spec:
  controllerName: gateway.envoyproxy.io/gatewayclass-controller
---
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: nobody-owns-this
spec:
  controllerName: example.com/no-such-controller
EOF
kubectl wait gatewayclass/eg --for=condition=Accepted --timeout=110s
kubectl get gatewayclass
kubectl delete gatewayclass nobody-owns-this
```

Expected: two `created` lines, then `gatewayclass.gateway.networking.k8s.io/eg condition met`. The table shows `eg` with `CONTROLLER` `gateway.envoyproxy.io/gatewayclass-controller` and `ACCEPTED` `True`, and `nobody-owns-this` with `ACCEPTED` `Unknown`: the CRD's default status (`Waiting for controller`, reason `Pending`) is still there because no controller claims that name. A GatewayClass is cluster-scoped, so these commands name no namespace.

Now create a Gateway with the controller's defaults in `infra` and read why it is not programmed:

```bash
kubectl apply -n infra -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: demo-lb
spec:
  gatewayClassName: eg
  listeners:
  - name: http
    protocol: HTTP
    port: 80
EOF
kubectl wait gateway/demo-lb -n infra --for=condition=Programmed=false --timeout=110s
kubectl get gateway demo-lb -n infra -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
kd-wait LoadBalancer kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=demo-lb -o jsonpath='{.items[*].spec.type}'
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=demo-lb
kubectl delete gateway demo-lb -n infra
```

Expected on the module's kind cluster: `gateway.gateway.networking.k8s.io/demo-lb created` and `condition met`. The conditions read `Accepted=True Accepted: ...` and `Programmed=False AddressNotAssigned: No addresses have been assigned to the Gateway`. Envoy Gateway reports `AddressNotAssigned` both before it has created the Gateway's Service and when that Service has no external address, so `kd-wait` then waits for the Service. The table shows one `envoy-infra-demo-lb-<hash>` Service of `TYPE` `LoadBalancer` with `EXTERNAL-IP` `<pending>`: Envoy Gateway asked for a load balancer, and a cluster without a load-balancer controller has none to give, so the Gateway has no address. Nothing about routing is wrong. Deleting the Gateway makes the controller remove its Envoy Deployment and Service too.

This environment may differ: if it runs a load-balancer controller, the Service gets an `EXTERNAL-IP` and the Gateway becomes `Programmed=True`, so the wait for `Programmed=false` times out. Read the conditions and the Service anyway, then delete `demo-lb` and continue.

### Your task

Program a Gateway that does not depend on a load balancer. `infrastructure.parametersRef` is a standard Gateway field; what it points at, here an Envoy Gateway `EnvoyProxy` that asks for a ClusterIP Service, is implementation-specific. The listener admits routes only from namespaces labelled `gateway-access=true`.

```bash
kubectl apply -n infra -f - <<'EOF'
apiVersion: gateway.envoyproxy.io/v1alpha1
kind: EnvoyProxy
metadata:
  name: cluster-ip-proxy
spec:
  provider:
    type: Kubernetes
    kubernetes:
      envoyService:
        type: ClusterIP
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: web-gw
spec:
  gatewayClassName: eg
  infrastructure:
    parametersRef:
      group: gateway.envoyproxy.io
      kind: EnvoyProxy
      name: cluster-ip-proxy
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Selector
        selector:
          matchLabels:
            gateway-access: "true"
EOF
kubectl wait gateway/web-gw -n infra --for=condition=Programmed --timeout=110s
kubectl get gateway web-gw -n infra
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=web-gw
```

Expected: `envoyproxy.gateway.envoyproxy.io/cluster-ip-proxy created`, `gateway.gateway.networking.k8s.io/web-gw created`, and `condition met` once the Envoy Deployment is available, which can take a minute while the proxy image is pulled; if the wait times out, run it again. The Gateway table shows `CLASS` `eg`, an `ADDRESS` from the Service range and `PROGRAMMED` `True`: with a ClusterIP Service the controller reports the ClusterIP as the Gateway's address. The Service table shows `envoy-infra-web-gw-<hash>` of `TYPE` `ClusterIP`. That address is reachable only from inside the cluster, which is why the next steps send requests from `client`.

The check passes when GatewayClass `eg` is accepted and Gateway `infra/web-gw` is programmed with the ClusterIP of its own Envoy Service as its address.

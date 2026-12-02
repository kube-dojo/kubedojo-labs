## Step 4: A Selectorless Service With a Manual EndpointSlice

Give a backend outside any selector a stable name. A real cluster would point at a VM or a managed database; here one `web` Pod's IP stands in for that external address, so the test can succeed inside the cluster.

### Your task

Create a Service `external-web` **without a selector**, with one port named `http` on 80, and back it with an EndpointSlice `external-web-1` that you manage:

- label `kubernetes.io/service-name: external-web` (this ties the slice to the Service),
- label `endpointslice.kubernetes.io/managed-by: staff` (anything except the controller's own value, so the controller leaves it alone),
- address type `IPv4`, a port named `http` on 80/TCP matching the Service port name,
- one ready endpoint: the IP of the Pod `$POD` from Step 2.

The heredoc is unquoted on purpose, so the shell puts the IP into the manifest.

```bash
IP=$(kubectl -n endpoints-lab get pod "$POD" -o jsonpath='{.status.podIP}') && [ -n "$IP" ] && echo "$IP"
kubectl -n endpoints-lab apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: external-web
spec:
  ports:
  - name: http
    port: 80
    targetPort: 80
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: external-web-1
  labels:
    kubernetes.io/service-name: external-web
    endpointslice.kubernetes.io/managed-by: staff
addressType: IPv4
ports:
- name: http
  protocol: TCP
  port: 80
endpoints:
- addresses:
  - "$IP"
  conditions:
    ready: true
EOF
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=external-web
kd-wait '<title>Welcome to nginx!</title>' kd-title external-web
kubectl -n endpoints-lab get endpoints external-web
```

Expected: the Pod IP, `service/external-web created` and `endpointslice.discovery.k8s.io/external-web-1 created`. The slice table shows `external-web-1`, `IPv4`, `80` and the one IP. `PASS: <title>Welcome to nginx!</title>`: kube-proxy routed the Service to your hand-written endpoint. The last command prints the deprecation warning and `Error from server (NotFound): endpoints "external-web" not found`: nothing mirrors an EndpointSlice back into the legacy API, so the legacy view says this working Service has no endpoints at all. That is why `kubectl get endpoints` is not a diagnosis.

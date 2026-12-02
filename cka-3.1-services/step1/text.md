## Step 1: A ClusterIP With a Named targetPort

The `web` Deployment names its container port. Look at it first:

```bash
kubectl -n services-lab get deployment web -o jsonpath='{.spec.template.spec.containers[0].ports}{"\n"}'
```

You should see `[{"containerPort":80,"name":"http","protocol":"TCP"}]`.

### Your task

Create a Service named `web` in `services-lab`:

- type `ClusterIP` (the default),
- selector `app: web`,
- one port named `web` on port **80** whose `targetPort` is the container port **name** `http`.

```bash
kubectl -n services-lab apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
  - name: web
    port: 80
    targetPort: http
EOF
```

Now check each layer:

```bash
kubectl -n services-lab get svc web
kd-wait-ready web 2
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web
kd-title http://web
```

Expected: `service/web created`; `get svc` shows type `ClusterIP`, a cluster IP, `EXTERNAL-IP` `<none>` and `PORT(S)` `80/TCP`; `PASS: web has 2 ready endpoints`; one EndpointSlice `web-<suffix>` with `ADDRESSTYPE` `IPv4`, `PORTS` `80` and the two `web` Pod IPs; and `<title>Welcome to nginx!</title>`. The slice says port `80` although the Service never wrote 80 as its target: the name `http` was resolved to the number in each Pod.

Finally, find the object that records the ClusterIP allocation:

```bash
WEB_IP=$(kubectl -n services-lab get svc web -o jsonpath='{.spec.clusterIP}')
kubectl get servicecidrs
kubectl get ipaddresses "$WEB_IP"
```

`get servicecidrs` shows the default ServiceCIDR `kubernetes` with the cluster's Service range (`10.96.0.0/16` on a kind or default kubeadm cluster), and `get ipaddresses` shows one IPAddress named after the `web` ClusterIP with `PARENTREF` `services/services-lab/web`. If a manifest ever asks for a ClusterIP that is already taken, this is where you find its owner. ServiceCIDR and IPAddress are GA since Kubernetes 1.33; on an older cluster these two commands report that the resource type is unknown.

<details>
<summary>Why the client reaches the Pods</summary>

The Service selects `app=web` and sends traffic to the container port named `http`. The default `internalTrafficPolicy: Cluster` lets kube-proxy on any node forward to any ready endpoint.

</details>

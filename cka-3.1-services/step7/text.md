## Step 7: A LoadBalancer Without a Load-Balancer Controller

A LoadBalancer Service asks something outside Kubernetes, usually a cloud controller manager, to provision an external address and write it into `.status.loadBalancer.ingress`. A kubeadm or kind cluster without such a controller never gets one.

```bash
kubectl -n services-lab expose deployment web --type=LoadBalancer --name=web-lb --port=80 --target-port=http
kubectl -n services-lab get svc web-lb
kubectl -n services-lab get svc web-lb -o jsonpath='class={.spec.loadBalancerClass} ingress={.status.loadBalancer.ingress}{"\n"}'
```

Expected: `service/web-lb exposed`; `get svc` shows type `LoadBalancer`, `EXTERNAL-IP` `<pending>` and `PORT(S)` `80:<node port>/TCP`; the jsonpath line prints `class= ingress=`, an empty class and no ingress status.

`<pending>` means nothing has written the ingress status, so the request waits forever, while the node port underneath already works. On a cloud cluster you would read the cloud controller manager's events next; on kind you could install Cloud Provider KIND. If this environment does run a load-balancer controller, you will see an address instead of `<pending>`.

### Your task

Remove `web-lb` and confirm the removal:

```bash
kubectl -n services-lab delete svc web-lb
kubectl -n services-lab get svc web-lb
```

Expected: `service "web-lb" deleted` (kubectl 1.37 adds `from services-lab namespace`), and the second command fails with `Error from server (NotFound): services "web-lb" not found`, which proves the removal.

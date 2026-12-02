## Step 3: NodePort, Automatic and Fixed

Expose the Deployment as a NodePort and read the port Kubernetes chose:

```bash
kubectl -n services-lab expose deployment web --type=NodePort --name=web-np --port=80 --target-port=http
kubectl -n services-lab get svc web-np
```

Expected: `service/web-np exposed`, and `PORT(S)` reads `80:<node port>/TCP`. The default node-port range is `30000-32767`. Since Kubernetes 1.29 automatic assignment starts in the upper, dynamic band, `30086-32767` for the default range, and leaves the static band `30000-30085` for ports you choose yourself.

### Your task

Move `web-np` to the fixed node port **30080** without recreating it, then reach it through the node's address:

```bash
kubectl -n services-lab patch svc web-np --type=json -p '[{"op":"replace","path":"/spec/ports/0/nodePort","value":30080}]'
kubectl -n services-lab get svc web-np
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
echo "node address: $NODE_IP"
kd-title "http://$NODE_IP:30080"
kubectl -n services-lab get svc web-np -o jsonpath='ext={.spec.externalTrafficPolicy} int={.spec.internalTrafficPolicy}{"\n"}'
```

Expected: `service/web-np patched`; `PORT(S)` now reads `80:30080/TCP`; the node's InternalIP; the nginx title fetched through `<node IP>:30080`; and `ext=Cluster int=Cluster`, the default policies.

`kubectl expose` has no node-port flag, so a fixed port is set in YAML or patched in, as here. With `externalTrafficPolicy: Cluster` any node accepts the node-port traffic and forwards it to a ready Pod, even on another node; with `Local`, a node without a local ready endpoint would not forward it.

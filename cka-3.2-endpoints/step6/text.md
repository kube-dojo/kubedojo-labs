## Step 6: Headless Service DNS Follows Readiness

### Your task

Expose the same Pods through a headless Service `web-headless` (`clusterIP: None`, selector `app: web`, port 80) and check what DNS returns for it and for the normal `web` Service:

```bash
kubectl -n endpoints-lab apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
  - port: 80
EOF
kubectl -n endpoints-lab get svc web web-headless
kd-wait 3 kd-dns-count web-headless
kd-dns-count web
```

Expected: `service/web-headless created`. `get svc` shows `web` with a cluster IP and `web-headless` with `None`. `PASS: 3`: the headless name returns one A record per ready Pod. The normal Service returns `1`, its ClusterIP. To read the full answers yourself, run `kubectl -n endpoints-lab exec client -- nslookup web-headless.endpoints-lab.svc.cluster.local`.

Now drain the same Pod as in Step 2 and watch DNS follow readiness, then restore it:

```bash
kubectl -n endpoints-lab exec "$POD" -- touch /tmp/drain
kd-wait 2 kd-dns-count web-headless
kubectl -n endpoints-lab exec "$POD" -- rm /tmp/drain
kd-wait 3 kd-dns-count web-headless
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
```

Expected: `PASS: 2`, then `PASS: 3` and `PASS: true true true`. CoreDNS publishes only endpoints whose `ready` condition is true, and kubeadm's CoreDNS configuration (since kubeadm 1.32) does not cache answers for the cluster domain, so DNS follows the slice within a few probe periods. On a cluster whose Corefile still caches `cluster.local`, the change can take up to 30 seconds longer.

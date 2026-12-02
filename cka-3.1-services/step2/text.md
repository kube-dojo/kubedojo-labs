## Step 2: Break a Selector, Then Repair It

`kubectl create service` looks like the quick way to make a Service for `web`, but it writes its own selector. Create one and read what it selected:

```bash
kubectl -n services-lab create service clusterip web-broken --tcp=80:80
kubectl -n services-lab get svc web-broken -o jsonpath='{.spec.selector}{"\n"}'
kd-wait-ready web-broken 0
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web-broken
kubectl -n services-lab describe svc web-broken
```

Expected: `service/web-broken created`; the selector prints `{"app":"web-broken"}`, a label no Pod carries; `PASS: web-broken has 0 ready endpoints`; the slice `web-broken-<suffix>` shows `ENDPOINTS` `<unset>`; and `describe` shows a ClusterIP but no endpoints.

Predict whether the client will see a timeout or a refusal, then try it:

```bash
kubectl -n services-lab exec client -- wget -qO- -T 3 http://web-broken
```

Expected: `wget: can't connect to remote host (<ClusterIP>): Connection refused`, then `command terminated with exit code 1`. kube-proxy rejects traffic to a Service that has no endpoints, so the failure is immediate. The Service exists, has a ClusterIP and resolves in DNS, yet has nowhere to send traffic; the empty EndpointSlice is the evidence.

### Your task

Repair `web-broken` in place so that it selects the `web` Pods, then prove the repair:

```bash
kubectl -n services-lab set selector service web-broken app=web
kd-wait-ready web-broken 2
kd-title http://web-broken
```

Expected: `service/web-broken selector updated`, `PASS: web-broken has 2 ready endpoints`, and `<title>Welcome to nginx!</title>`. The `selector updated` message alone proves nothing; the endpoint count and a successful request do.

<details>
<summary>Why not delete and recreate?</summary>

`kubectl create service` always writes `app=<service name>`. `kubectl expose deployment web` would have copied the Deployment's selector instead. Repairing in place keeps the ClusterIP that clients may already have resolved.

</details>

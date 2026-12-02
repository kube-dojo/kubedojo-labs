## Step 3: Diagnose an Empty Slice

`kubectl create service clusterip` writes a selector `app=<service name>`, which matches nothing here. Use it to produce the classic empty Service, then diagnose it:

```bash
kubectl -n endpoints-lab create service clusterip broken --tcp=80:80
kd-wait IPv4 kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken -o jsonpath='{.items[*].addressType}'
kd-wait '' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken \
  -o jsonpath='{.items[*].endpoints[*].addresses[*]}'
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken
kubectl -n endpoints-lab get svc broken -o jsonpath='{.spec.selector}{"\n"}'
kubectl -n endpoints-lab get pods -l app=broken
kubectl -n endpoints-lab get pods --show-labels
```

Expected: `service/broken created`, `PASS: IPv4` once the controller has written the Service's one slice, and `PASS: ` (an empty expected output, reached only when the command succeeds): the slice exists and holds no addresses. The table shows `broken-<suffix>` with `ADDRESSTYPE` `IPv4`, `PORTS` `<unset>` and `ENDPOINTS` `<unset>`. The selector is `{"app":"broken"}`, `get pods -l app=broken` prints `No resources found in endpoints-lab namespace.`, and the label listing shows the `web` Pods labelled `app=web` (plus `pod-template-hash`) and `client` with no labels. The selector and the labels disagree: that is the whole diagnosis.

### Your task

Fix the selector of `broken` in place so that it selects the `web` Pods, and prove it:

```bash
kubectl -n endpoints-lab set selector service broken app=web
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken
```

Expected: `service/broken selector updated`, `PASS: true true true`, and a slice with `PORTS` `80` and three Pod IPs. Nothing about the Pods changed; the Service simply started selecting them. Recreating it with `kubectl expose deployment web` would also work, because `expose` copies the Deployment's selector.

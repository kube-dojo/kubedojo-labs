## Step 3: Headless, SRV, Pod and ExternalName Records

The setup created two more Services in `dns-lab`: the headless `web-headless` (`clusterIP: None`, same selector and named port `http` as `web`) and the ExternalName `api-alias`, an alias for `kubernetes.default.svc.cluster.local`. You created both kinds yourself in the Services and EndpointSlices labs; here you read the records DNS publishes for them.

### Your task

```bash
kubectl -n dns-lab get service web-headless api-alias
kubectl -n dns-lab get endpointslices -l kubernetes.io/service-name=web-headless
kubectl -n dns-lab exec client -- dig +short web-headless.dns-lab.svc.cluster.local
kubectl -n dns-lab exec client -- dig +short SRV _http._tcp.web.dns-lab.svc.cluster.local
kubectl -n dns-lab exec client -- dig +short SRV _http._tcp.web-headless.dns-lab.svc.cluster.local
kubectl -n dns-lab exec client -- dig +short api-alias.dns-lab.svc.cluster.local
CLIENT_IP=$(kubectl -n dns-lab get pod client -o jsonpath='{.status.podIP}') && echo "client Pod IP: $CLIENT_IP"
test "$(kubectl -n dns-lab exec client -- dig +short "${CLIENT_IP//./-}.dns-lab.pod.cluster.local")" = "$CLIENT_IP" && echo 'the Pod record returns the client IP'
kubectl -n dns-lab exec client -- dig +short 10-0-0-99.dns-lab.pod.cluster.local
```

Expected:

- `web-headless` with `CLUSTER-IP` `None`, and `api-alias` of type `ExternalName` with `EXTERNAL-IP` `kubernetes.default.svc.cluster.local`.
- The headless EndpointSlice lists port `8080` and the two `web` Pod IPs, and the headless lookup prints those two IPs (in either order, because `loadbalance` shuffles answers) instead of a ClusterIP.
- The ClusterIP SRV query prints one line, `0 100 80 web.dns-lab.svc.cluster.local.`: priority, weight, the Service port and the Service name.
- The headless SRV query prints two lines of the form `0 50 8080 10-244-0-N.web-headless.dns-lab.svc.cluster.local.`: the weight is shared between the two endpoints, the port is the endpoint's target port, and the target is each Pod IP with dashes.
- The ExternalName lookup prints the CNAME target `kubernetes.default.svc.cluster.local.` and then `10.96.0.1`, the `kubernetes` Service ClusterIP that CoreDNS resolved for you.
- `the Pod record returns the client IP`, and `10-0-0-99.dns-lab.pod.cluster.local` prints `10.0.0.99` even though no Pod has that address: that is what `pods insecure` means.

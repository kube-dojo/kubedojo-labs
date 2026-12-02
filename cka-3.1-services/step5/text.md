## Step 5: ExternalName as a DNS Alias

An ExternalName Service exists only in DNS: CoreDNS answers its name with a CNAME record, and the client resolves and connects to the target itself. No kube-proxy rule and no EndpointSlice is involved.

### Your task

Create an ExternalName Service `web-alias` that aliases the `web` Service's full name, `web.services-lab.svc.cluster.local`. Pointing it at a name inside the cluster keeps the step independent of internet access; for a real external dependency you would use its public DNS name.

```bash
kubectl -n services-lab create service externalname web-alias --external-name=web.services-lab.svc.cluster.local
kubectl -n services-lab get svc web-alias
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web-alias
kd-lookup web-alias.services-lab.svc.cluster.local
kd-title http://web-alias
```

Expected:

- `service/web-alias created`; `get svc` shows type `ExternalName`, `CLUSTER-IP` `<none>`, `EXTERNAL-IP` `web.services-lab.svc.cluster.local` and `PORT(S)` `<none>`.
- `No resources found in services-lab namespace.`: an ExternalName Service has no selector and no endpoints.
- The lookup shows `canonical name = web.services-lab.svc.cluster.local` and then the `web` ClusterIP.
- The nginx title, because the client followed the alias to the `web` Service.

Because only DNS changes, an ExternalName cannot fix reachability, TLS names or authentication for its target.

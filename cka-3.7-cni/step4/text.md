## Step 4: Prove Service and DNS Reachability

Put a ClusterIP Service in front of both web Pods and test it by name. `kubectl create service clusterip web` writes the selector `app=web`, which both web Pods carry.

### Your task

Create the Service `web` on port 80 and prove the client reaches it by name:

```bash
kubectl -n cni-lab create service clusterip web --tcp=80:80
kd-retry kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://web/
kubectl -n cni-lab get service web
kubectl -n cni-lab get endpointslices -l kubernetes.io/service-name=web
kubectl -n cni-lab exec client -- nslookup web.cni-lab.svc.cluster.local | grep -A1 '^Name:'
kubectl -n cni-lab exec client -- cat /etc/resolv.conf
```

Expected: `service/web created`, then a `PASS:` line once kube-proxy (or whatever implements Services on this cluster) has programmed the Service. `get service` shows `web` of type `ClusterIP` with an address from the Service range you recorded in step 2 and `80/TCP`; the EndpointSlice lists both web Pod IPs with port `80`. The lookup prints `Name: web.cni-lab.svc.cluster.local` and `Address:` with the Service's ClusterIP; the `grep` decides that command's result, because BusyBox `nslookup`'s exit status is not a reliable success signal. `resolv.conf` shows the cluster DNS Service address as `nameserver` (`10.96.0.10` on kind), a `search` line starting `cni-lab.svc.cluster.local svc.cluster.local cluster.local`, and `options ndots:5`.

The request to `http://web/` used every layer at once: the short name expanded through the search list, CoreDNS answered with the ClusterIP, kube-proxy translated the ClusterIP to one of the two Pod IPs, and the CNI plugin carried the packet. Because step 3 already proved both Pod IP paths, a failure here would point at the Service layer: the EndpointSlice, kube-proxy or DNS. The full-name lookup separates DNS from the rest; Module 3.3 explains how BusyBox `nslookup` treats short names. The check repeats the request by the Service's full name.

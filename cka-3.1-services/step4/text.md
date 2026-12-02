## Step 4: A Headless Service and DNS

A headless Service has a selector and EndpointSlices but no virtual IP, so DNS answers with the ready Pod addresses and the client chooses among them.

### Your task

Create a headless Service `web-headless` for the same Pods, then compare what DNS returns for it and for the normal `web` Service:

```bash
kubectl -n services-lab expose deployment web --name=web-headless --cluster-ip=None --port=80 --target-port=http
kubectl -n services-lab get svc web-headless
kd-wait-ready web-headless 2
kd-lookup web-headless.services-lab.svc.cluster.local
kd-lookup web.services-lab.svc.cluster.local
kubectl -n services-lab get pods -l app=web -o wide
```

Expected:

- `service/web-headless exposed`; `get svc` shows `CLUSTER-IP` `None` and `PORT(S)` `80/TCP`.
- `PASS: web-headless has 2 ready endpoints`.
- The headless lookup returns two `Address:` lines, the two Pod IPs that `get pods -o wide` lists, and `answers: 2`.
- The normal lookup returns one `Address:` line, the `web` ClusterIP, and `answers: 1`.

The `Server:` and `Address: <ip>:53` lines at the top name the cluster DNS server, not an answer. BusyBox `nslookup` also asks for IPv6 records and may print a line saying it found no answer for them; in an IPv4-only cluster that is expected.

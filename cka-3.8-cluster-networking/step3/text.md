## Step 3: Compare Service Access With Direct Endpoint Access

This step isolates Service translation from direct Pod reachability. First call the Service by name, then call the endpoint you recorded by its Pod IP.

```bash
kd-http ok http://trace-svc
kd-http ok "http://${EP_IP:?run step 2 first}"
```

Expected: `PASS ok: http://trace-svc` and `PASS ok: http://<Pod IP>`.

If both work, the basic path is healthy. Decide now which layer you would suspect in each failure pattern, because Step 7 asks you to use the comparison:

- Direct endpoint access works but Service access fails: Service translation (kube-proxy rules, the Service `port` and `targetPort`, conntrack).
- Both fail: policy, the network plugin, a route, or the application listener.

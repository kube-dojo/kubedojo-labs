## Step 8: Restore Connectivity and Verify the Restore

Remove the policy and prove, with traffic, that both paths work again.

### Your task

```bash
kubectl -n trace-lab delete networkpolicy deny-trace-backend
kd-wait-http ok http://trace-svc
kd-http ok "http://$EP_IP"
```

Expected: `networkpolicy.networking.k8s.io "deny-trace-backend" deleted` (kubectl 1.37 adds `from trace-lab namespace`), then `PASS ok: http://trace-svc` and `PASS ok: http://<Pod IP>`. The first check retries because the network plugin removes its filtering after your command returns.

The restore is verified only by these two passing checks; the deletion message alone proves nothing about the data path. Another policy that selects the backend, for example one left over from an earlier experiment, would keep both requests timing out after this deletion, and the check for this step tests traffic for exactly that reason.

## Step 7: Introduce a NetworkPolicy Failure

Now create a controlled failure that blocks ingress to the backend Pods, and prove it with traffic. A NetworkPolicy is only an API object: the network plugin enforces it, and a plugin that does not implement NetworkPolicy accepts the object and filters nothing. On the module's kind cluster, kindnet enforces policy, and its policy controller fails open: if it cannot start, kindnet logs a line ending `skipping network policies`. Read that log if your cluster runs kindnet, as a hint only; the traffic tests below are the proof.

```bash
if KN=$(kubectl -n kube-system logs daemonset/kindnet 2>/dev/null); then grep -i 'skipping network policies' <<<"$KN" || echo 'No "skipping network policies" line in the kindnet log.'; else echo 'No kindnet log here: rely on the traffic tests below.'; fi
CONTROL_IP=$(kubectl -n trace-lab get pod control -o jsonpath='{.status.podIP}') && [ -n "$CONTROL_IP" ] && echo "control: $CONTROL_IP"
kd-http ok "http://$CONTROL_IP"
```

Expected: one of the two log messages, then `control:` with the control Pod's IP and `PASS ok: http://<control IP>`. The control Pod is labelled `app=control`, so the policy below does not select it.

### Your task

Apply a policy that selects the backend Pods and allows no ingress, then prove the failure layer by layer:

```bash
kubectl -n trace-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-trace-backend
spec:
  podSelector:
    matchLabels:
      app: trace-backend
  policyTypes:
  - Ingress
EOF
kd-dns trace-svc "$SVC_IP"
kd-wait-http timeout http://trace-svc
kd-http timeout "http://$EP_IP"
kd-http ok "http://$CONTROL_IP"
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc
```

Expected: `networkpolicy.networking.k8s.io/deny-trace-backend created`, then `PASS dns: trace-svc -> <ClusterIP>` and `PASS timeout: http://trace-svc`. Policies take effect asynchronously, which is why that first traffic check retries; it hides the error output of its attempts, so it prints only the `PASS` line. The direct check prints `curl`'s timeout message and `kubectl`'s `command terminated with exit code 28`, then `PASS timeout: http://<Pod IP>`. The control still prints `PASS ok`, so the client and its network work and only the selected Pods are cut off. The EndpointSlice still lists both Pod IPs: a NetworkPolicy changes which packets are delivered, not which endpoints the Service has.

Use the three-layer model to explain the failure. DNS still works, the Service still has endpoints, and the direct endpoint test fails the same way as the Service test, so the evidence points to policy or network-plugin enforcement rather than kube-proxy. The symptom is a timeout, not a refusal, because the policy drops the packets silently.

If `kd-wait-http timeout` prints `FAIL: expected timeout, got exit 0 and HTTP status '200'` while the control answers, this cluster's network plugin does not enforce NetworkPolicy: the object exists and nothing is filtered. That is a real finding about the cluster, not a mistake in the policy, and the check for this step cannot pass there.

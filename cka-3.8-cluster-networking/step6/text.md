## Step 6: Inspect Conntrack for the Service Flow

Conntrack inspection is easiest immediately after generating traffic, while the closed connection's entry is still in `TIME_WAIT`. If Step 4 showed `conntrack: present`, the node's own tool reads the node's table directly; the command checks again and says so if the tool is missing.

```bash
kd-http ok http://trace-svc
if command -v conntrack >/dev/null; then sudo conntrack -L -p tcp -d "$SVC_IP"; else echo 'conntrack is not installed on this node; use the debug Pod below.'; fi
```

Expected: `PASS ok: http://trace-svc`, then at least one line of the form

`tcp 6 <seconds> TIME_WAIT src=<client IP> dst=<ClusterIP> sport=<port> dport=80 src=<Pod IP> dst=<client IP> sport=80 dport=<port> [ASSURED] mark=0 use=1`

and a summary such as `conntrack v1.4.x (conntrack-tools): N flow entries have been shown.` The first half is the connection as the client opened it, to the ClusterIP; the second half is the reply direction, from the backend Pod IP that really answered. That pair is the NAT mapping conntrack keeps so the reply reaches the client as if it came from the ClusterIP. Step 5's connection can appear too, with fewer seconds left.

If your node has no `conntrack`, read the same table from a debug Pod in the node's network namespace, then exit it: `kubectl debug node/<node> -it --profile=netadmin --image=nicolaka/netshoot:v0.17 -- conntrack -L -p tcp -d <ClusterIP>`. A network plugin that load-balances Services in eBPF keeps its own connection table instead, and this command shows no entry for the ClusterIP.

## Step 4: Read the Node's Service Translation

Use node-level inspection only after you have proven that the Service and its endpoints exist. First check which tools this node has, because the evidence lives in different tools on different clusters. Then read the proxy mode from object state, because the mode decides which tool holds the rules.

```bash
for tool in conntrack iptables nft tcpdump; do if command -v "$tool" >/dev/null; then echo "$tool: present"; else echo "$tool: absent"; fi; done
KP=$(kubectl -n kube-system get configmap kube-proxy -o jsonpath='{.data.config\.conf}') && grep -E '^mode:' <<<"$KP"
```

Expected: one `present` or `absent` line per tool, then the configured mode. On the module's kind node, `conntrack`, `iptables` and `nft` are present and `tcpdump` is absent (which is why Step 5 captures from a Pod), and the mode line reads `mode: iptables`, the value kind writes into its kube-proxy configuration. Other clusters differ:

- `mode: ""` means kube-proxy uses its platform default, `iptables` on Linux in Kubernetes 1.37 (a future release changes the default to `nftables`).
- `mode: nftables` keeps the rules in the nftables table `ip kube-proxy`; `mode: ipvs` keeps them in IPVS (deprecated since 1.35).
- If the ConfigMap read fails, the cluster may not run kube-proxy at all (a kube-proxy replacement in the network plugin); then neither command below finds the Service, and the plugin's own tools hold the evidence.

Now read the rules kube-proxy programmed for `trace-svc`. This is the `iptables` command, guarded like every node-tool command in this lab; if your mode line reads `nftables`, run `sudo nft list table ip kube-proxy | grep -F 'trace-lab/trace-svc'` instead.

```bash
if command -v iptables-save >/dev/null; then sudo iptables-save -t nat | grep -F 'trace-lab/trace-svc'; else echo 'iptables-save is not installed on this node.'; fi
kd-dnat trace-lab/trace-svc
```

Expected in `iptables` mode (the order can differ):

- a `-A KUBE-SERVICES` rule for `-d <ClusterIP>/32` and `--dport 80` with the comment `"trace-lab/trace-svc cluster IP"` that jumps to a `KUBE-SVC-<hash>` chain;
- in that chain, a rule that sends traffic not from the Pod range to `KUBE-MARK-MASQ`, and two rules commented `"trace-lab/trace-svc -> <Pod IP>:80"`, the first with `-m statistic --mode random --probability 0.50000000000`, each jumping to a `KUBE-SEP-<hash>` chain;
- in each `KUBE-SEP-<hash>` chain, a `-s <Pod IP>/32 ... -j KUBE-MARK-MASQ` rule (the hairpin masquerade) and a `-j DNAT --to-destination <Pod IP>:80` rule.

`kd-dnat` names the rule source it read (`iptables` or `nftables`), prints the DNAT targets and the Service's ready EndpointSlice addresses, and ends with `MATCH: one DNAT target per ready endpoint`: kube-proxy turned the EndpointSlice into exactly one DNAT rule per ready endpoint. If it fails with "no iptables or nftables kube-proxy rules", check the mode line first: `ipvs` mode and kube-proxy replacements keep no such rules.

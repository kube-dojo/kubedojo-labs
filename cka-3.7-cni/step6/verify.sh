#!/bin/bash
# Step 6: host-web-1 runs with hostNetwork, its Pod IP is its node's
# InternalIP and the client fetches nginx there; host-web-2 declares the same
# port with hostNetwork and stays Pending because the node has no free port;
# host-dns-clusterfirstwithhostnet uses the cluster DNS Service as nameserver
# and resolves the kubernetes Service. Each traffic or DNS test is bounded.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }

web1=$(kubectl -n cni-lab get pod host-web-1 -o jsonpath='{.spec.hostNetwork} {.status.conditions[?(@.type=="Ready")].status} {.spec.nodeName} {.status.podIP}' 2>/dev/null) ||
  fail "Pod host-web-1 not found in cni-lab"
read -r hostnet ready node podip <<<"$web1"
[ "$hostnet" = true ] || fail "host-web-1 does not use hostNetwork: true"
[ "$ready" = True ] || fail "host-web-1 is not Ready"
node_ip=$(kubectl get node "$node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null) ||
  fail "cannot read node '$node'"
[ -n "$node_ip" ] && [ "$podip" = "$node_ip" ] || fail "host-web-1's Pod IP '$podip' is not its node's InternalIP '$node_ip'"
timeout 20 kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$node_ip/" >/dev/null 2>&1 ||
  fail "client cannot fetch http://$node_ip/ (host-web-1 on the node's address) within 10 seconds"

web2=$(kubectl -n cni-lab get pod host-web-2 -o jsonpath='{.spec.hostNetwork} {.spec.containers[0].ports[0].hostPort} {.status.phase}|{.status.conditions[?(@.type=="PodScheduled")].status}|{.status.conditions[?(@.type=="PodScheduled")].message}' 2>/dev/null) ||
  fail "Pod host-web-2 not found in cni-lab"
[ "${web2%%|*}" = "true 80 Pending" ] || fail "host-web-2 is '${web2%%|*}'; expected hostNetwork true, hostPort 80 and phase Pending"
rest=${web2#*|}
[ "${rest%%|*}" = False ] || fail "host-web-2 has no PodScheduled=False condition"
grep -qF "didn't have free ports" <<<"${rest#*|}" || fail "host-web-2 is not Pending on a port conflict: ${rest#*|}"

dns=$(kubectl -n cni-lab get pod host-dns-clusterfirstwithhostnet -o jsonpath='{.spec.hostNetwork} {.spec.dnsPolicy} {.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null) ||
  fail "Pod host-dns-clusterfirstwithhostnet not found in cni-lab"
[ "$dns" = "true ClusterFirstWithHostNet True" ] ||
  fail "host-dns-clusterfirstwithhostnet is '$dns'; expected hostNetwork true, dnsPolicy ClusterFirstWithHostNet, Ready"
dns_ip=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "cannot read Service kube-dns in kube-system"
api_ip=$(kubectl -n default get service kubernetes -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "cannot read Service kubernetes in default"
[ -n "$dns_ip" ] && [ -n "$api_ip" ] || fail "kube-dns or kubernetes has no ClusterIP"
servers=$(timeout 20 kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- cat /etc/resolv.conf 2>/dev/null) ||
  fail "cannot read host-dns-clusterfirstwithhostnet's /etc/resolv.conf"
[ "$(awk '$1 == "nameserver" {print $2}' <<<"$servers")" = "$dns_ip" ] ||
  fail "host-dns-clusterfirstwithhostnet does not use the cluster DNS Service $dns_ip as its only nameserver"
# BusyBox nslookup's exit status is not a reliable success signal, so the
# answer itself decides: the name's line must be followed by the ClusterIP.
answer=$(timeout 20 kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- nslookup kubernetes.default.svc.cluster.local 2>/dev/null)
grep -A1 -E '^Name:[[:space:]]+kubernetes\.default\.svc\.cluster\.local$' <<<"$answer" |
  grep -qE "^Address:[[:space:]]+${api_ip//./\\.}$" ||
  fail "host-dns-clusterfirstwithhostnet does not resolve kubernetes.default.svc.cluster.local to $api_ip"
echo "PASS: host-web-1 serves on $node_ip, host-web-2 is Pending on the port, and the ClusterFirstWithHostNet Pod uses cluster DNS."
exit 0

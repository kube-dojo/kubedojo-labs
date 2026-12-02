#!/bin/bash
# Step 4: Pod custom-dns in dns-lab runs agnhost:2.39 with dnsPolicy None and a
# dnsConfig of exactly: nameserver = the kube-dns ClusterIP, search =
# dns-other.svc.cluster.local, option ndots = 2; and it is Ready.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
dns_ip=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "cannot read the kube-dns Service"
[ -n "$dns_ip" ] || fail "the kube-dns Service has no ClusterIP"
spec=$(kubectl -n dns-lab get pod custom-dns -o jsonpath='{.spec.dnsPolicy}|{.spec.dnsConfig.nameservers[*]}|{.spec.dnsConfig.searches[*]}|{range .spec.dnsConfig.options[*]}{.name}={.value} {end}|{.spec.containers[*].image}|{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null) ||
  fail "Pod custom-dns not found in dns-lab"
want="None|$dns_ip|dns-other.svc.cluster.local|ndots=2 |registry.k8s.io/e2e-test-images/agnhost:2.39|True"
[ "$spec" = "$want" ] || fail "custom-dns is '$spec'; want '$want'"
echo "PASS: custom-dns uses only the resolver settings its dnsConfig supplies."
exit 0

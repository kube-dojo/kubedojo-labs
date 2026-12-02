#!/bin/bash
# Step 4: the backend's egress is limited to DNS and the database. Proven with
# traffic: the backend resolves the database Service name and reaches the
# database Pod, and it cannot reach CoreDNS on its metrics port 9153 while the
# frontend, which has no egress policy, can (the positive control). Without
# egress isolation, or with a DNS rule that names no ports, the backend would
# reach port 9153 too.
# Exit 0 when met, 1 when not. A failed kubectl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}' 2>/dev/null) && [ -n "$database_ip" ] ||
  fail "cannot read the IP of Pod database in netpol-lab"
coredns_ip=$(kubectl -n kube-system get pods -l k8s-app=kube-dns --field-selector=status.phase=Running \
  -o jsonpath='{.items[0].status.podIP}' 2>/dev/null) && [ -n "$coredns_ip" ] ||
  fail "cannot read the IP of a running CoreDNS Pod (label k8s-app=kube-dns)"
kd-dns succeeds backend database.netpol-lab.svc.cluster.local >/dev/null 2>&1 ||
  fail "backend cannot resolve database.netpol-lab.svc.cluster.local: allow its DNS egress to CoreDNS on port 53"
kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/" >/dev/null 2>&1 ||
  fail "backend cannot reach database ($database_ip) on port 80: allow its egress to tier=database"
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$coredns_ip:9153/metrics" >/dev/null 2>&1 ||
  fail "control failed: frontend cannot reach CoreDNS ($coredns_ip) on port 9153, so a blocked backend request would prove nothing"
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$coredns_ip:9153/metrics" >/dev/null 2>&1 ||
  fail "backend reaches CoreDNS on port 9153: its egress is not limited to DNS on port 53 and the database"
echo "PASS: the backend resolves names and reaches the database, and its other egress stays blocked."
exit 0

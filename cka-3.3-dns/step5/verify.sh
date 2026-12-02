#!/bin/bash
# Step 5: every CoreDNS replica serves the new hosts entry and still resolves
# Service names. Each Ready, non-terminating CoreDNS Pod is asked directly by
# its own Pod IP, because a lookup through the kube-dns Service can be answered
# by one replica that reloaded while another has not. The number of such Pods
# must equal the Deployment's replicas.
# Exit 0 when met, 1 when not. A failed kubectl or dig call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
web_ip=$(kubectl -n dns-lab get service web -o jsonpath='{.spec.clusterIP}' 2>/dev/null) ||
  fail "cannot read Service web in dns-lab"
replicas=$(kubectl -n kube-system get deployment coredns -o jsonpath='{.spec.replicas}' 2>/dev/null) ||
  fail "cannot read the coredns Deployment"
pods=$(kubectl -n kube-system get pods -l k8s-app=kube-dns -o jsonpath='{range .items[*]}{.metadata.name} ready={.status.conditions[?(@.type=="Ready")].status} ip={.status.podIP} deleting={.metadata.deletionTimestamp}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the CoreDNS Pods"
total=0
while read -r pod ready ip deleting; do
  [ "$ready" = ready=True ] && [ "$deleting" = deleting= ] && [ "$ip" != ip= ] || continue
  total=$((total + 1))
  legacy=$(kubectl -n dns-lab exec client -- dig +short +time=2 +tries=2 "@${ip#ip=}" legacy-api.internal 2>/dev/null) ||
    fail "replica $pod did not answer for legacy-api.internal"
  [ "$legacy" = 10.0.5.100 ] ||
    fail "replica $pod answers legacy-api.internal with '${legacy:-no address}', not 10.0.5.100; it has not loaded the hosts entry"
  service=$(kubectl -n dns-lab exec client -- dig +short +time=2 +tries=2 "@${ip#ip=}" web.dns-lab.svc.cluster.local 2>/dev/null) ||
    fail "replica $pod did not answer for web.dns-lab.svc.cluster.local"
  [ -n "$web_ip" ] && [ "$service" = "$web_ip" ] ||
    fail "replica $pod answers web.dns-lab.svc.cluster.local with '${service:-no address}', not $web_ip; keep fallthrough in the hosts block"
done <<<"$pods"
[ "$total" -gt 0 ] && [ "$total" = "$replicas" ] ||
  fail "$total Ready CoreDNS Pods, but the Deployment wants $replicas"
echo "PASS: all $total CoreDNS replicas serve legacy-api.internal and still resolve Service names."
exit 0

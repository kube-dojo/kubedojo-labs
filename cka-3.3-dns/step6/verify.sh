#!/bin/bash
# Step 6: the CoreDNS Corefile is the one this cluster started with (recorded
# read-only by setup), CoreDNS is Ready again with all its replicas, and every
# replica runs the restored file: asked directly by its own Pod IP, none answers
# legacy-api.internal with 10.0.5.100 and each still resolves Service names.
# Exit 0 when met, 1 when not. A failed kubectl or dig call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
record=/var/lib/kubedojo/cka-3.3-dns/Corefile.original
[ -s "$record" ] || fail "the setup record of the original Corefile is missing"
live=$(kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' 2>/dev/null) ||
  fail "cannot read the coredns ConfigMap"
[ "$live" = "$(cat "$record")" ] || fail "the coredns ConfigMap differs from the Corefile this cluster started with"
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
  [ "$legacy" != 10.0.5.100 ] ||
    fail "replica $pod still serves legacy-api.internal -> 10.0.5.100; it has not loaded the restored Corefile"
  service=$(kubectl -n dns-lab exec client -- dig +short +time=2 +tries=2 "@${ip#ip=}" web.dns-lab.svc.cluster.local 2>/dev/null) ||
    fail "replica $pod did not answer for web.dns-lab.svc.cluster.local"
  [ -n "$web_ip" ] && [ "$service" = "$web_ip" ] ||
    fail "replica $pod answers web.dns-lab.svc.cluster.local with '${service:-no address}', not $web_ip"
done <<<"$pods"
[ "$total" -gt 0 ] && [ "$total" = "$replicas" ] ||
  fail "$total Ready CoreDNS Pods, but the Deployment wants $replicas"
echo "PASS: the original Corefile is back and all $total CoreDNS replicas run it."
exit 0

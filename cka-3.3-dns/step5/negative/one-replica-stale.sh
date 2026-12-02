#!/bin/bash
# Leaves only every-replica-entry unmet, deterministically: every replica first
# runs the hosts entry; then the ConfigMap goes back to the original Corefile and
# one replica is replaced, so the new Pod starts without the entry while the
# other replica (or replicas) still serve it. A check through the kube-dns
# Service could pass here; a per-replica check must not. Service names keep
# resolving on every replica.
set -euo pipefail
original=/var/lib/kubedojo/cka-3.3-dns/Corefile.original
work=$(mktemp -d)
awk '{ print } /^ *ready$/ { print "    hosts {"; print "       10.0.5.100 legacy-api.internal"; print "       fallthrough"; print "    }" }' \
  "$original" > "$work/Corefile.new"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$work/Corefile.new" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kd-coredns every legacy-api.internal 10.0.5.100 30
kubectl -n kube-system create configmap coredns --from-file=Corefile="$original" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
# Replace one Ready replica that is not already terminating.
victim=$(kubectl -n kube-system get pods -l k8s-app=kube-dns -o jsonpath='{range .items[*]}{.metadata.name} ready={.status.conditions[?(@.type=="Ready")].status} deleting={.metadata.deletionTimestamp}{"\n"}{end}' |
  awk '$2 == "ready=True" && $3 == "deleting=" { print $1; exit }')
[ -n "$victim" ]
kubectl -n kube-system delete pod "$victim" --wait=false
# The replacement Pod reads the original Corefile at start. Wait until the
# Deployment again has its full number of Ready, non-terminating replicas, all
# of which resolve Service names.
kd-coredns every web.dns-lab.svc.cluster.local "$(kubectl -n dns-lab get service web -o jsonpath='{.spec.clusterIP}')" 60
rm -rf "$work"

#!/bin/bash
# Leaves only service-names unmet: every replica serves the hosts entry, but the
# hosts block lacks fallthrough, so Service names get SERVFAIL on every replica.
set -euo pipefail
original=/var/lib/kubedojo/cka-3.3-dns/Corefile.original
work=$(mktemp -d)
awk '{ print } /^ *ready$/ { print "    hosts {"; print "       10.0.5.100 legacy-api.internal"; print "    }" }' \
  "$original" > "$work/Corefile.new"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$work/Corefile.new" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kd-coredns every legacy-api.internal 10.0.5.100 30
rm -rf "$work"

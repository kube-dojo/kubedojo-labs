#!/bin/bash
# Author path: the same edit, applied to every replica at once by a restart.
# A restart is safe here only because this exact Corefile is known to parse;
# the learner path waits for each replica's own reload instead.
set -euo pipefail
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$HOME/Corefile.before"
grep -qx ' *ready' "$HOME/Corefile.before"
awk '{ print } /^ *ready$/ { print "    hosts {"; print "       10.0.5.100 legacy-api.internal"; print "       fallthrough"; print "    }" }' \
  "$HOME/Corefile.before" > "$HOME/Corefile.new"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.new" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kd-coredns every legacy-api.internal 10.0.5.100 30

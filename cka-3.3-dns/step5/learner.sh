#!/bin/bash
# expect-exit: 0
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$HOME/Corefile.before"

# expect-exit: 0
grep -qx ' *ready' "$HOME/Corefile.before" &&
  awk '{ print } /^ *ready$/ { print "    hosts {"; print "       10.0.5.100 legacy-api.internal"; print "       fallthrough"; print "    }" }' \
    "$HOME/Corefile.before" > "$HOME/Corefile.new"

# expect-exit: 1
# expect-output: \A\d+a\d+,\d+\n> +hosts \{\n> +10\.0\.5\.100 legacy-api\.internal\n> +fallthrough\n> +\}\n\Z
diff "$HOME/Corefile.before" "$HOME/Corefile.new"

# expect-exit: 0
# expect-output: ^configmap/coredns replaced$
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.new" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -

# expect-exit: 0
# expect-output: ^pod/coredns-\S+ annotated$
# expect-output: ^PASS after \d+s: [1-9]\d* of \d+ CoreDNS replicas answer legacy-api\.internal with '10\.0\.5\.100'$
for attempt in 1 2; do
  kubectl -n kube-system annotate pods -l k8s-app=kube-dns --overwrite corefile-changed-at="$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)"
  kd-coredns first legacy-api.internal 10.0.5.100 60 && break
done

# expect-exit: 0
# expect-output: \A(pod/coredns-\S+ annotated\n)+\Z
kubectl -n kube-system annotate pods -l k8s-app=kube-dns --overwrite corefile-changed-at="$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)"

# expect-exit: 0
# expect-output: ^PASS after \d+s: (\d+) of \1 CoreDNS replicas answer legacy-api\.internal with '10\.0\.5\.100'$
kd-coredns every legacy-api.internal 10.0.5.100 110

# expect-exit: 0
# expect-output: ^PASS after \d+s: (\d+) of \1 CoreDNS replicas answer web\.dns-lab\.svc\.cluster\.local with '10\.96\.\d+\.\d+'$
kd-coredns every web.dns-lab.svc.cluster.local "$WEB_IP" 30

# expect-exit: 0
# expect-output: ^\[pod/coredns-\S+\] .*plugin/reload: Running configuration SHA512 = [0-9a-f]+$
kubectl -n kube-system logs -l k8s-app=kube-dns --tail=20 --prefix

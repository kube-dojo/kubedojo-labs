#!/bin/bash
# expect-exit: 0
# expect-output: ^configmap/coredns replaced$
kubectl -n kube-system create configmap coredns --from-file=Corefile="$HOME/Corefile.before" --dry-run=client -o yaml |
  kubectl -n kube-system replace -f -

# expect-exit: 0
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$HOME/Corefile.live"

# expect-exit: 0
# expect-output: \Acoredns ConfigMap matches the saved Corefile\n\Z
diff "$HOME/Corefile.before" "$HOME/Corefile.live" && echo 'coredns ConfigMap matches the saved Corefile'

# expect-exit: 0
# expect-output: ^deployment\.apps/coredns restarted$
kubectl -n kube-system rollout restart deployment/coredns

# expect-exit: 0
# expect-output: ^deployment "coredns" successfully rolled out$
kubectl -n kube-system rollout status deployment/coredns --timeout=90s

# expect-exit: 0
# expect-output: ^PASS after \d+s: (\d+) of \1 CoreDNS replicas answer legacy-api\.internal with '\(no address\)'$
kd-coredns every legacy-api.internal '' 60

# expect-exit: 0
# expect-output: ^PASS after \d+s: (\d+) of \1 CoreDNS replicas answer web\.dns-lab\.svc\.cluster\.local with '10\.96\.\d+\.\d+'$
kd-coredns every web.dns-lab.svc.cluster.local "$WEB_IP" 30

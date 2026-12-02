#!/bin/bash
# expect-exit: 0
# expect-output: ^dns-lab web: 10\.96\.\d+\.\d+$
WEB_IP=$(kubectl -n dns-lab get service web -o jsonpath='{.spec.clusterIP}') && echo "dns-lab web: $WEB_IP"

# expect-exit: 0
# expect-output: ^dns-other web: 10\.96\.\d+\.\d+$
OTHER_IP=$(kubectl -n dns-other get service web -o jsonpath='{.spec.clusterIP}') && echo "dns-other web: $OTHER_IP"

# expect-exit: 0
# expect-output: \A10\.96\.\d+\.\d+\n\Z
kubectl -n dns-lab exec client -- dig +short +search web

# expect-exit: 0
# expect-output: \A10\.96\.\d+\.\d+\n\Z
kubectl -n dns-lab exec client -- dig +short +search web.dns-lab

# expect-exit: 0
# expect-output: \A10\.96\.\d+\.\d+\n\Z
kubectl -n dns-lab exec client -- dig +short web.dns-lab.svc.cluster.local

# expect-exit: 0
# expect-output: \A\Z
kubectl -n dns-lab exec client -- dig +short web

# expect-exit: 0
# expect-output: \Aweb-[a-z0-9]+-[a-z0-9]+\n?\Z
kubectl -n dns-lab exec client -- curl -sS --max-time 3 http://web.dns-lab/hostname

# expect-exit: 0
# expect-output: ^web resolves to the dns-lab Service$
test "$(kubectl -n dns-lab exec client -- dig +short +search web)" = "$WEB_IP" && echo 'web resolves to the dns-lab Service'

# expect-exit: 0
# expect-output: ^web\.dns-other resolves to the dns-other Service$
test "$(kubectl -n dns-lab exec client -- dig +short +search web.dns-other)" = "$OTHER_IP" && echo 'web.dns-other resolves to the dns-other Service'

# expect-exit: 0
# expect-output: \A10\.96\.\d+\.\d+\n\Z
kubectl -n dns-lab exec client -- dig +short web.dns-other.svc.cluster.local

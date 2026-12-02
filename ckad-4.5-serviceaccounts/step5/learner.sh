#!/bin/bash
# expect-exit: 0
# expect-output: ^Username\s+system:serviceaccount:sa-lab:dojo-reader$
# expect-output: ^Groups\s+\[.*\bsystem:serviceaccounts(?=\s|\]).*$
# expect-output: ^Groups\s+\[.*\bsystem:serviceaccounts:sa-lab(?=\s|\]).*$
# expect-output: ^Groups\s+\[.*\bsystem:authenticated(?=\s|\]).*$
kubectl --request-timeout=10s -n sa-lab auth whoami --as=system:serviceaccount:sa-lab:dojo-reader

# expect-exit: 0
# expect-output: \Ayes\n\Z
kd-sa-can-i list-pods

# expect-exit: 0
# expect-output: \Ano\n\Z
kd-sa-can-i get-secrets

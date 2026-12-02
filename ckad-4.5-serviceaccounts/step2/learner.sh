#!/bin/bash
# expect-exit: 0
# expect-output: \Aca\.crt\nnamespace\ntoken\n\Z
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 ls -1 /var/run/secrets/kubernetes.io/serviceaccount/

# expect-exit: 0
# expect-output: \Asa-lab\n?\Z
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 cat /var/run/secrets/kubernetes.io/serviceaccount/namespace

# expect-exit: 0
# expect-output: ^claims: aud exp iat iss jti kubernetes\.io name namespace nbf node pod serviceaccount sub uid warnafter[ ]*$
# expect-output: ^aud: "https://kubernetes\.default\.svc\.cluster\.local"$
# expect-output: ^Pod binding: sa-reader UID matches$
# expect-output: ^exp in 36[45] days \([0-9]+ minutes\)$
# expect-output: ^warnafter in (1[2-9]|[2-5][0-9]|60) minutes$
kd-sa-claims

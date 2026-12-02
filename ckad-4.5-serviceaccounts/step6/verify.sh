#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
state=$(kubectl --request-timeout=10s -n sa-lab get pod dojo-no-api \
  -o jsonpath='sa={.spec.serviceAccountName} automount={.spec.automountServiceAccountToken} volumes={.spec.volumes}{"\n"}') ||
  fail 'Read the stored dojo-no-api Pod in sa-lab.'
[[ $state == sa=default\ * ]] || fail "Expected admission to assign the default identity. Found: $state"
[[ $state == *' automount=false '* ]] || fail "Set automountServiceAccountToken to false on the Pod. Found: $state"
[[ $state == *' volumes=' ]] || fail "Expected no volumes on dojo-no-api. Found: $state"
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s ||
  fail 'dojo-no-api did not become Ready; inspect the Pod events.'
observed=$(kubectl --request-timeout=25s -n sa-lab exec dojo-no-api -- timeout 20 sh -ec '
  if [ -e /var/run/secrets/kubernetes.io/serviceaccount/token ] ||
     [ -L /var/run/secrets/kubernetes.io/serviceaccount/token ]; then
    echo "A ServiceAccount token file exists." >&2
    exit 1
  fi
  echo "no ServiceAccount token file"
' 2>&1) ||
  fail "Cannot prove token file absence inside dojo-no-api. kubectl reported: $observed"
[[ $observed == 'no ServiceAccount token file' ]] ||
  fail "Unexpected in-container observation: $observed"
echo 'PASS: dojo-no-api has the default identity, automount disabled and no token file.'

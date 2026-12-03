#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

ref=$(kd-sec get pod secret-broken -o 'jsonpath={.spec.containers[0].env[?(@.name=="MISSING_VALUE")].valueFrom.secretKeyRef.name}|{.spec.containers[0].env[?(@.name=="MISSING_VALUE")].valueFrom.secretKeyRef.key}' 2>&1) ||
  fail "cannot read the MISSING_VALUE reference of Pod secret-broken: $ref"
[[ $ref == 'app-secret|db-password' ]] ||
  fail "expected MISSING_VALUE to reference the existing key db-password of app-secret, got $ref"
# shellcheck disable=SC2016 # The Go template, not the shell, expands $k.
keys=$(kd-sec get secret app-secret -o go-template='{{range $k, $v := .data}}{{$k}} {{end}}' 2>&1) ||
  fail "cannot list the keys of Secret app-secret: $keys"
[[ $keys == 'api-key db-password ' ]] ||
  fail "expected app-secret to keep exactly api-key and db-password; correct the reference, not the data. Keys: $keys"
ready=$(kd-sec wait --for=condition=Ready pod/secret-broken --timeout=30s 2>&1) ||
  fail "Pod secret-broken is not Ready: $ready"
encoded=$(kd-sec get secret app-secret -o 'jsonpath={.data.db-password}' 2>&1) ||
  fail "cannot read key db-password of Secret app-secret: $encoded"
value=$(kd-sec exec secret-broken -- timeout 20 printenv MISSING_VALUE 2>&1) ||
  fail "cannot read MISSING_VALUE with printenv in Pod secret-broken: $value"
[[ -n $encoded && $value == "$(printf '%s' "$encoded" | base64 -d)" ]] ||
  fail 'MISSING_VALUE in secret-broken does not equal the db-password value of app-secret'
echo 'PASS: the replaced secret-broken reads MISSING_VALUE from db-password.'

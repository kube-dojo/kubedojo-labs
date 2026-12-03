#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Behaviour first: what the container sees. The stored volume comes last.
ready=$(kd-sec wait --for=condition=Ready pod/secret-projected --timeout=30s 2>&1) ||
  fail "Pod secret-projected is not Ready: $ready"
# The ..data directory holds every projected file, including any hidden from plain ls.
files=$(kd-sec exec secret-projected -- timeout 20 ls -A /config/..data 2>&1) ||
  fail "cannot list the projected files in Pod secret-projected: $files"
[[ $files == db-password ]] || fail "expected db-password as the only projected file, got: ${files//$'\n'/ }"
encoded=$(kd-sec get secret app-secret -o 'jsonpath={.data.db-password}' 2>&1) ||
  fail "cannot read key db-password of Secret app-secret: $encoded"
content=$(kd-sec exec secret-projected -- timeout 20 cat /config/db-password 2>&1) ||
  fail "cannot read /config/db-password in Pod secret-projected: $content"
[[ -n $encoded && $content == "$(printf '%s' "$encoded" | base64 -d)" ]] ||
  fail '/config/db-password does not hold the db-password value of app-secret'
mode=$(kd-sec exec secret-projected -- timeout 20 stat -L -c '%a %n' /config/db-password 2>&1) ||
  fail "cannot stat /config/db-password in Pod secret-projected: $mode"
[[ $mode == '400 /config/db-password' ]] || fail "expected mode 400 on /config/db-password, got $mode"

stored=$(kd-sec get pod secret-projected -o 'jsonpath={.spec.volumes[?(@.name=="db")].secret.secretName}|{.spec.volumes[?(@.name=="db")].secret.defaultMode}|{.spec.volumes[?(@.name=="db")].secret.items}|{.spec.containers[0].volumeMounts[?(@.name=="db")].mountPath}' 2>&1) ||
  fail "cannot read the db volume of Pod secret-projected: $stored"
[[ $stored == 'app-secret|256|[{"key":"db-password","path":"db-password"}]|/config' ]] ||
  fail "expected only key db-password of app-secret projected as db-password at /config with defaultMode 0400, got $stored"
echo 'PASS: secret-projected exposes only db-password, with mode 400.'

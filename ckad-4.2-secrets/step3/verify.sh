#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# The true value comes from the stored Secret, never from the learner's manifest or output.
secret_value() {
  local encoded
  encoded=$(kd-sec get secret app-secret -o "jsonpath={.data.$1}" 2>&1) ||
    fail "cannot read key $1 of Secret app-secret: $encoded"
  [[ -n $encoded ]] || fail "Secret app-secret has no key $1"
  printf '%s' "$encoded" | base64 -d
}
in_pod() {
  local output
  output=$(kd-sec exec secret-env -- timeout 20 printenv "$1" 2>&1) ||
    fail "cannot read $1 with printenv in Pod secret-env: $output"
  printf '%s' "$output"
}

# Behaviour first: what the process receives. The stored references come last.
ready=$(kd-sec wait --for=condition=Ready pod/secret-env --timeout=30s 2>&1) ||
  fail "Pod secret-env is not Ready: $ready"
names=$(kd-sec exec secret-env -- timeout 20 sh -c 'env | cut -d= -f1 | grep -E "^(API_KEY|APP_)" | sort' 2>&1) ||
  fail "cannot list the variable names in Pod secret-env: $names"
[[ $names == $'API_KEY\nAPP_api-key\nAPP_db-password' ]] ||
  fail "expected the variables API_KEY, APP_api-key and APP_db-password, got: ${names//$'\n'/ }"
api_key=$(secret_value api-key) || exit 1
db_password=$(secret_value db-password) || exit 1
for pair in API_KEY:api-key APP_api-key:api-key APP_db-password:db-password; do
  variable=${pair%%:*}
  key=${pair#*:}
  value=$(in_pod "$variable") || exit 1
  want=$api_key
  [[ $key == db-password ]] && want=$db_password
  [[ $value == "$want" ]] || fail "$variable in secret-env does not equal the $key value of app-secret"
done
refs=$(kd-sec get pod secret-env -o 'jsonpath={.spec.containers[0].env[?(@.name=="API_KEY")].valueFrom.secretKeyRef.name}|{.spec.containers[0].env[?(@.name=="API_KEY")].valueFrom.secretKeyRef.key}|{.spec.containers[0].envFrom[*].prefix}|{.spec.containers[0].envFrom[*].secretRef.name}' 2>&1) ||
  fail "cannot read the Secret references of Pod secret-env: $refs"
[[ $refs == 'app-secret|api-key|APP_|app-secret' ]] ||
  fail "expected API_KEY from app-secret key api-key and one envFrom of app-secret with prefix APP_, got $refs"
echo 'PASS: secret-env receives API_KEY and both prefixed keys from app-secret.'

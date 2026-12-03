#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Compare encoded strings: command substitution would hide a trailing newline in a decoded value.
encode() { printf '%s' "$1" | base64 -w0; }

stored=$(kd-sec get secret app-secret -o 'jsonpath={.type}|{.data.api-key}|{.data.db-password}' 2>&1) ||
  fail "cannot read Secret app-secret: $stored"
# shellcheck disable=SC2016 # The Go template, not the shell, expands $k.
keys=$(kd-sec get secret app-secret -o go-template='{{range $k, $v := .data}}{{$k}} {{end}}' 2>&1) ||
  fail "cannot list the keys of Secret app-secret: $keys"
[[ $keys == 'api-key db-password ' ]] || fail "expected exactly the keys api-key and db-password, got: $keys"
want="Opaque|$(encode lab-api-key-placeholder)|$(encode lab-db-password-placeholder)"
[[ $stored == "$want" ]] ||
  fail "expected an Opaque Secret whose keys decode to exactly the two placeholders. Stored type and encoded values: $stored"
echo 'PASS: app-secret holds exactly the two placeholder values.'

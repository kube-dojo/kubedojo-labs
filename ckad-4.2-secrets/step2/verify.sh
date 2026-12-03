#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Compare encoded strings: command substitution would hide a trailing newline in a decoded value.
# %b expands the \n escape in the expected value.
encode() { printf '%b' "$1" | base64 -w0; }

# shellcheck disable=SC2016 # The Go template, not the shell, expands $k.
keys=$(kd-sec get secret newline-demo -o go-template='{{range $k, $v := .data}}{{$k}} {{end}}' 2>&1) ||
  fail "cannot list the keys of Secret newline-demo: $keys"
[[ $keys == 'exact with-newline ' ]] || fail "expected exactly the keys exact and with-newline, got: $keys"
exact=$(kd-sec get secret newline-demo -o 'jsonpath={.data.exact}' 2>&1) ||
  fail "cannot read key exact of Secret newline-demo: $exact"
[[ $exact == "$(encode 'lab-pass')" ]] ||
  fail "expected key exact to hold the 8 bytes lab-pass with no newline, stored encoding: $exact"
newline=$(kd-sec get secret newline-demo -o 'jsonpath={.data.with-newline}' 2>&1) ||
  fail "cannot read key with-newline of Secret newline-demo: $newline"
[[ $newline == "$(encode 'lab-pass\n')" ]] ||
  fail "expected key with-newline to hold the 9 bytes lab-pass and a newline, stored encoding: $newline"
echo 'PASS: newline-demo stores lab-pass with and without the trailing newline.'

#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# --ignore-not-found separates "gone" (empty output) from a failed read.
found=$(kd-pod get pod webapp --ignore-not-found -o 'jsonpath={.metadata.name}|{.metadata.deletionTimestamp}' 2>&1) ||
  fail "cannot read Pod webapp: $found"
[[ -z $found ]] || fail "Pod webapp still exists (name|deletionTimestamp: $found)"
echo 'PASS: Pod webapp is gone.'

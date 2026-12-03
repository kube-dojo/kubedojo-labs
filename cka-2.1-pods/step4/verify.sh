#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

tier=$(kd-pod get pod webapp -o 'jsonpath={.metadata.labels.tier}' 2>&1) ||
  fail "cannot read the labels of Pod webapp: $tier"
[[ $tier == frontend ]] || fail "Pod webapp has tier='$tier', not tier=frontend"

# Repeat the refused patch as a server-side dry run: the API server must still
# refuse it for the immutable-field reason, and must store nothing.
kd-must-fail 'spec: Forbidden: pod updates may not change fields other than' \
  kd-pod patch pod webapp --dry-run=server --type=json \
  -p '[{"op":"add","path":"/spec/containers/0/env","value":[{"name":"MODE","value":"debug"}]}]' >/dev/null ||
  fail 'the environment patch was not refused with "spec: Forbidden: pod updates may not change fields other than"'
env=$(kd-pod get pod webapp -o 'jsonpath={.spec.containers[0].env}' 2>&1) ||
  fail "cannot read the environment of web: $env"
[[ -z $env ]] || fail "web has a stored environment, so a refused change was stored: $env"
echo 'PASS: webapp carries tier=frontend, and its container environment stays immutable.'

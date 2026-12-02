#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
absent() {
  local name=$1 group=$2 result
  result=$(cdlab --request-timeout=8s get crd "$name" --ignore-not-found -o name) ||
    fail "could not query CRD $name"
  [[ -z $result ]] || fail "CRD $name still exists"
  cdlab discovery "$group" '' || exit 1
}
absent websites.example.com example.com
cdlab refuse '(NotFound): the server could not find the requested resource' \
  --request-timeout=8s get --raw /apis/example.com/v1/namespaces/crd-lab/websites/my-blog ||
  fail 'the old Website endpoint did not return the expected NotFound'
absent backuppolicies.drill.example.com drill.example.com
echo 'PASS: both CRDs are gone from fresh discovery, and the old Website endpoint returns NotFound.'

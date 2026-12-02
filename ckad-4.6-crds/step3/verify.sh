#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

shop=$(cdlab --request-timeout=8s get websites.example.com my-shop -o jsonpath='{.spec.domain}|{.spec.replicas}') ||
  fail 'could not read my-shop'
[[ $shop == 'shop.example.com|1' ]] || fail "expected my-shop domain and one replica, got [$shop]"
blog=$(cdlab --request-timeout=8s get websites.example.com my-blog -o jsonpath='{.spec.domain}|{.spec.replicas}') ||
  fail 'could not read my-blog'
[[ $blog == 'blog.example.com|2' ]] || fail "expected my-blog domain and two replicas, got [$blog]"
cdlab refuse 'application/strategic-merge-patch+json is not supported by example.com/v1, Kind=Website' \
  --request-timeout=8s patch websites.example.com my-blog --dry-run=server \
  -p '{"spec":{"replicas":4}}' ||
  fail 'the live API did not return the expected strategic merge refusal'
echo 'PASS: my-shop has one replica, my-blog has two, and the API refuses strategic merge for Websites.'

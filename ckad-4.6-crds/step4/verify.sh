#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

caches=$(cdlab --request-timeout=8s get caches.drill.example.com -o name) ||
  fail 'could not list stored Caches'
[[ $caches == 'cache.drill.example.com/good-cache' ]] ||
  fail "expected good-cache as the only stored Cache, got [$caches]"
valid=$(cdlab --request-timeout=8s get caches.drill.example.com good-cache -o jsonpath='{.spec.memoryLimit}|{.spec.policy}') ||
  fail 'could not read good-cache'
[[ $valid == '256|lru' ]] || fail "expected good-cache with memoryLimit 256 and policy lru, got [$valid]"

schema=$(cdlab --request-timeout=8s get crd caches.drill.example.com -o jsonpath='{range .spec.versions[0].schema.openAPIV3Schema.properties.spec.required[*]}{.}{","}{end}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.memoryLimit.type}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.memoryLimit.minimum}|{range .spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.policy.enum[*]}{.}{","}{end}|{.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.polcy.type}') ||
  fail 'could not read the Cache schema'
[[ $schema == 'memoryLimit,|integer|128|lru,lfu,|' ]] ||
  fail "expected required integer memoryLimit >=128, policy enum lru/lfu and no polcy property, got [$schema]"

for probe in bad-type too-small bad-policy no-limit typo; do
  cdlab cache-refuse "$probe" --dry-run=server || fail "Cache probe $probe did not return its named refusal"
done
echo 'PASS: all five invalid Cache cases are refused and only the corrected object is stored.'

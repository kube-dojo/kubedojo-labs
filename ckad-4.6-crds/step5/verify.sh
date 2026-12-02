#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

cache=$(cdlab --request-timeout=8s get crd caches.drill.example.com --ignore-not-found -o name) ||
  fail 'could not query the Cache CRD'
[[ -z $cache ]] || fail "expected the Cache CRD to be removed, got [$cache]"

api=$(cdlab --request-timeout=8s get crd backuppolicies.drill.example.com -o jsonpath='{.spec.group}|{.spec.scope}|{.spec.names.plural}|{.spec.names.singular}|{.spec.names.kind}|{.spec.names.shortNames[0]}|{.spec.names.categories[0]}|{range .spec.versions[*]}{.name}:{.served}:{.storage}{end}|{.status.conditions[?(@.type=="Established")].status}') ||
  fail 'could not read backuppolicies.drill.example.com'
[[ $api == 'drill.example.com|Cluster|backuppolicies|backuppolicy|BackupPolicy|bp|drill|v1:true:true|True' ]] ||
  fail "expected an established cluster-scoped BackupPolicy v1 with alias bp and category drill, got [$api]"
cdlab discovery drill.example.com backuppolicies.drill.example.com || exit 1
policy=$(cdlab --request-timeout=8s get bp nightly -o jsonpath='{.metadata.namespace}|{.spec.schedule}|{.spec.retentionDays}') ||
  fail 'could not read nightly through alias bp'
[[ $policy == '|0 2 * * *|7' ]] || fail "expected no namespace, the nightly schedule and retention of seven days, got [$policy]"
category=$(cdlab --request-timeout=8s get drill -o name) || fail 'could not list the drill category'
grep -Fxq 'backuppolicy.drill.example.com/nightly' <<<"$category" ||
  fail "nightly was missing from the drill category, got [$category]"
echo 'PASS: Cache has been removed and the cluster-scoped nightly policy is available.'

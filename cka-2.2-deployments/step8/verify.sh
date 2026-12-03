#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
update=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e
bad=registry.invalid/nginx:never-published

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.template.spec.containers[0].image}|{.spec.template.spec.containers[0].env}|{.metadata.generation}|{.status.observedGeneration}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
IFS='|' read -r image env generation observed updated available <<<"$state"
[[ $image == "$initial" && -z $env ]] ||
  fail "expected the original template, $initial with no environment, got $image and env ${env:-none}"
[[ $observed == "$generation" && $updated == 5 && $available == 5 ]] ||
  fail "expected the rollout complete with 5 updated and available Pods (generation|observed|updated|available), got $generation|$observed|$updated|$available"

# Restoring revision 1 reuses its ReplicaSet as revision 6 and records 1 in its revision history.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}|{.spec.replicas}|{.metadata.annotations.deployment\.kubernetes\.io/revision-history}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
sets=$(sort -n <<<"$sets")
expected="3|$bad||0|"$'\n'"4|$update||0|2"$'\n'"5|$initial|practice|0|"$'\n'"6|$initial||5|1"
[[ $sets == "$expected" ]] ||
  fail "expected the revision-1 ReplicaSet restored as revision 6 with five replicas, got: ${sets//$'\n'/; }"
echo 'PASS: revision 1 is restored as revision 6, the original nginx 1.30.8 template.'

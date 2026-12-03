#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9

found=$(kd-deploy get deployment scale-test --ignore-not-found -o name 2>&1) ||
  fail "cannot read Deployment scale-test: $found"
[[ $found == deployment.apps/scale-test ]] || fail 'Deployment scale-test does not exist in deploy-lab'

# The scale to zero is history now; the deployment controller recorded it as an event.
events=$(kd-deploy get events --field-selector 'involvedObject.kind=Deployment,involvedObject.name=scale-test,reason=ScalingReplicaSet' \
  -o 'jsonpath={range .items[*]}{.message}{"\n"}{end}' 2>&1) ||
  fail "cannot read the scaling events of scale-test: $events"
grep -Eq '^Scaled down replica set scale-test-[a-z0-9]+ (from 2 to 0|to 0 from 2)$' <<<"$events" ||
  fail "no event shows scale-test's ReplicaSet scaled from 2 to 0; events: ${events//$'\n'/; }"

state=$(kd-deploy get deployment scale-test -o 'jsonpath={.spec.replicas}|{.metadata.generation}|{.status.observedGeneration}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment scale-test: $state"
IFS='|' read -r replicas generation observed available <<<"$state"
[[ $replicas == 2 && $observed == "$generation" && $available == 2 ]] ||
  fail "expected 2 replicas, observed and available (replicas|generation|observed|available), got $state"

# The same template restored capacity: one ReplicaSet, still revision 1.
sets=$(kd-deploy get rs -l app=scale-test -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.replicas}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of scale-test: $sets"
[[ $sets == "1|$initial|2" ]] ||
  fail "expected one revision-1 ReplicaSet of $initial with 2 replicas, got: ${sets//$'\n'/; }"
echo 'PASS: scale-test went to zero and back to two available replicas on the same ReplicaSet.'

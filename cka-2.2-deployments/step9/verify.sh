#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
update=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e

found=$(kd-deploy get deployment recreate-demo --ignore-not-found -o name 2>&1) ||
  fail "cannot read Deployment recreate-demo: $found"
[[ $found == deployment.apps/recreate-demo ]] || fail 'Deployment recreate-demo does not exist in deploy-lab'

# Behaviour: Recreate scales the old ReplicaSet from 2 straight to 0 before the new one
# starts. A rolling update with these defaults steps it down 2, 1, 0 instead.
events=$(kd-deploy get events --field-selector 'involvedObject.kind=Deployment,involvedObject.name=recreate-demo,reason=ScalingReplicaSet' \
  -o 'jsonpath={range .items[*]}{.message}{"\n"}{end}' 2>&1) ||
  fail "cannot read the scaling events of recreate-demo: $events"
grep -Eq '^Scaled down replica set recreate-demo-[a-z0-9]+ (from 2 to 0|to 0 from 2)$' <<<"$events" ||
  fail "no event shows the old ReplicaSet scaled from 2 straight to 0, as Recreate does; events: ${events//$'\n'/; }"

state=$(kd-deploy get deployment recreate-demo -o 'jsonpath={.spec.strategy.type}|{.spec.strategy.rollingUpdate}|{.spec.template.spec.containers[0].image}|{.metadata.generation}|{.status.observedGeneration}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment recreate-demo: $state"
IFS='|' read -r strategy rolling image generation observed updated available <<<"$state"
[[ $strategy == Recreate && -z $rolling ]] ||
  fail "expected the Recreate strategy with no rollingUpdate settings, got $strategy and ${rolling:-none}"
[[ $image == "$update" && $observed == "$generation" && $updated == 2 && $available == 2 ]] ||
  fail "expected $update rolled out with 2 updated and available Pods, got $image ($generation|$observed|$updated|$available)"

sets=$(kd-deploy get rs -l app=recreate-demo -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.replicas}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of recreate-demo: $sets"
sets=$(sort -n <<<"$sets")
[[ $sets == "1|$initial|0"$'\n'"2|$update|2" ]] ||
  fail "expected revision 1 ($initial) at 0 and revision 2 ($update) at 2, got: ${sets//$'\n'/; }"

applied=$(kd-deploy get deployment recreate-demo -o 'jsonpath={.metadata.annotations.kubectl\.kubernetes\.io/last-applied-configuration}' 2>&1) ||
  fail "cannot read the annotations of recreate-demo: $applied"
[[ -n $applied ]] || fail 'recreate-demo was not created by applying the generated manifest'
echo 'PASS: recreate-demo was replaced all at once with the Recreate strategy and runs nginx 1.31.10.'

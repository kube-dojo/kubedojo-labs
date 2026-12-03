#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
update=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e
bad=registry.invalid/nginx:never-published

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.paused}|{.spec.template.spec.containers[0].image}|{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}|{.metadata.generation}|{.status.observedGeneration}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
IFS='|' read -r paused image mode generation observed updated available <<<"$state"
[[ $paused != true ]] || fail 'Deployment webapp is still paused'
[[ $image == "$initial" && $mode == practice ]] ||
  fail "expected the template image $initial with WORKLOAD_MODE=practice, got $image and WORKLOAD_MODE=${mode:-unset}"
[[ $observed == "$generation" && $updated == 5 && $available == 5 ]] ||
  fail "expected the resumed rollout complete with 5 updated and available Pods (generation|observed|updated|available), got $generation|$observed|$updated|$available"

# One rollout for both changes adds exactly revision 5 and keeps revision 1.
# Two rollouts add two revisions, or renumber revision 1 when the image comes first.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}|{.spec.replicas}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
sets=$(sort -n <<<"$sets")
expected="1|$initial||0"$'\n'"3|$bad||0"$'\n'"4|$update||0"$'\n'"5|$initial|practice|5"
[[ $sets == "$expected" ]] ||
  fail "expected revisions 1, 3 and 4 at zero and one new revision 5 with both changes, got: ${sets//$'\n'/; }"
echo 'PASS: one rollout, revision 5, applied the image and the environment variable together.'

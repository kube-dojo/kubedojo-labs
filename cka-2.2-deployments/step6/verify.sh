#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
update=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e
bad=registry.invalid/nginx:never-published

condition=$(kd-deploy get deployment webapp -o 'jsonpath={range .status.conditions[?(@.type=="Progressing")]}{.status}|{.reason}{end}' 2>&1) ||
  fail "cannot read the conditions of Deployment webapp: $condition"
[[ $condition == 'True|NewReplicaSetAvailable' ]] ||
  fail "expected the Progressing condition True with reason NewReplicaSetAvailable, got ${condition:-none}"

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.template.spec.containers[0].image}|{.spec.replicas}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
[[ $state == "$update|5|5|5" ]] ||
  fail "expected the template image $update with 5 replicas, all updated and available, got $state"

# Undo reuses the revision-2 ReplicaSet and renumbers it 4; the failed revision 3 stays at zero.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.replicas}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
sets=$(sort -n <<<"$sets")
[[ $sets == "1|$initial|0"$'\n'"3|$bad|0"$'\n'"4|$update|5" ]] ||
  fail "expected revisions 1 ($initial, 0), 3 ($bad, 0) and 4 ($update, 5), got: ${sets//$'\n'/; }"

deadline=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.progressDeadlineSeconds}' 2>&1) ||
  fail "cannot read the progress deadline of webapp: $deadline"
[[ $deadline == 600 ]] || fail "webapp's progress deadline is ${deadline:-unset} seconds, not the restored 600"
echo 'PASS: webapp is back on nginx 1.31.10 as revision 4, with the 600-second deadline restored.'

#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
bad=registry.invalid/nginx:never-published

# The controller's own verdict, read without waiting: before the step it is still progressing.
condition=$(kd-deploy get deployment webapp -o 'jsonpath={range .status.conditions[?(@.type=="Progressing")]}{.status}|{.reason}{end}' 2>&1) ||
  fail "cannot read the conditions of Deployment webapp: $condition"
[[ $condition == 'False|ProgressDeadlineExceeded' ]] ||
  fail "expected the Progressing condition False with reason ProgressDeadlineExceeded, got ${condition:-none}"

# The cause: the new ReplicaSet's Pods cannot pull the image.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.spec.template.spec.containers[0].image} {.metadata.labels.pod-template-hash}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
hash=$(awk -v image="$bad" '$1 == image { print $2 }' <<<"$sets")
[[ -n $hash ]] || fail "no ReplicaSet of webapp uses $bad"
waiting=$(kd-deploy get pods -l "app=webapp,pod-template-hash=$hash" -o 'jsonpath={range .items[*]}{.status.containerStatuses[0].state.waiting.reason}{" "}{end}' 2>&1) ||
  fail "cannot read the Pods of the new ReplicaSet: $waiting"
[[ $waiting =~ ^((ErrImagePull|ImagePullBackOff)\ )+$ ]] ||
  fail "expected the new ReplicaSet's Pods to wait on ErrImagePull or ImagePullBackOff, got ${waiting:-no Pods}"

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.progressDeadlineSeconds}|{.spec.template.spec.containers[0].image}|{.metadata.annotations.kubernetes\.io/change-cause}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
IFS='|' read -r deadline image cause available <<<"$state"
[[ $deadline == 25 && $image == "$bad" && $cause == 'Intentionally unpullable image' ]] ||
  fail "expected a 25-second deadline, the image $bad and the change cause 'Intentionally unpullable image', got $state"
(( available >= 4 )) || fail "the rollout should keep at least 4 of 5 old Pods available, got ${available:-0}"
echo "PASS: webapp exceeded its 25-second progress deadline while $available old Pods kept serving."

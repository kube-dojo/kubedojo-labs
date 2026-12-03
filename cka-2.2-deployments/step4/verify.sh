#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
update=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e

cause=$(kd-deploy get deployment webapp -o 'jsonpath={.metadata.annotations.kubernetes\.io/change-cause}' 2>&1) ||
  fail "cannot read Deployment webapp: $cause"
[[ $cause == 'Switch NGINX image' ]] || fail "webapp's change-cause is '$cause', not 'Switch NGINX image'"

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.template.spec.containers[0].image}|{.spec.replicas}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
[[ $state == "$update|5|5|5" ]] ||
  fail "expected the template image $update with 5 replicas, all updated and available, got $state"

# Each ReplicaSet as revision, image, desired and available replicas, ordered by revision.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.spec.template.spec.containers[0].image}|{.spec.replicas}|{.status.availableReplicas}|{.metadata.labels.pod-template-hash}{"\n"}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
sets=$(sort -n <<<"$sets")
IFS='|' read -r old_rev old_image old_desired _ _ <<<"$(sed -n 1p <<<"$sets")"
IFS='|' read -r new_rev new_image new_desired new_available new_hash <<<"$(sed -n 2p <<<"$sets")"
[[ $(wc -l <<<"$sets") == 2 && $old_rev == 1 && $old_image == "$initial" && $old_desired == 0 ]] ||
  fail "expected the revision-1 ReplicaSet of $initial scaled to 0 and one newer ReplicaSet, got: ${sets//$'\n'/; }"
[[ $new_rev == 2 && $new_image == "$update" && $new_desired == 5 && $new_available == 5 ]] ||
  fail "expected a revision-2 ReplicaSet of $update with 5 available, got: ${sets//$'\n'/; }"

ready=$(kd-deploy get pods -l "app=webapp,pod-template-hash=$new_hash" -o 'jsonpath={range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{" "}{end}' 2>&1) ||
  fail "cannot read the Pods of the new ReplicaSet: $ready"
[[ $ready == 'True True True True True ' ]] || fail "expected five Ready Pods from the new ReplicaSet, got: ${ready:-none}"
echo 'PASS: webapp rolled out nginx 1.31.10 as revision 2 with its change cause recorded.'

#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

ready=$(kd-deploy get pods -l app=webapp -o 'jsonpath={range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{" "}{end}' 2>&1) ||
  fail "cannot read the Pods of webapp: $ready"
[[ $ready == 'True True True True True ' ]] || fail "expected five Ready Pods labelled app=webapp, got Ready states: ${ready:-none}"

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.replicas}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
[[ $state == '5|5|5' ]] || fail "expected 5 replicas, all updated and available (replicas|updated|available), got $state"

# Scaling changes the replica count of the existing ReplicaSet; it creates no new one.
sets=$(kd-deploy get rs -l app=webapp -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision}:{.spec.replicas}{" "}{end}' 2>&1) ||
  fail "cannot read the ReplicaSets of webapp: $sets"
[[ $sets == '1:5 ' ]] || fail "expected the single revision-1 ReplicaSet scaled to 5 (revision:replicas), got ${sets:-none}"
echo 'PASS: the revision-1 ReplicaSet of webapp now runs five available Pods.'

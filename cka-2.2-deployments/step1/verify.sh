#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
initial=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9

found=$(kd-deploy get deployment webapp --ignore-not-found -o name 2>&1) || fail "cannot read Deployment webapp: $found"
[[ $found == deployment.apps/webapp ]] || fail 'Deployment webapp does not exist in deploy-lab'

# Count the Pods that are actually Ready, not only the controller's summary.
ready=$(kd-deploy get pods -l app=webapp -o 'jsonpath={range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{" "}{end}' 2>&1) ||
  fail "cannot read the Pods of webapp: $ready"
[[ $ready == 'True True True ' ]] || fail "expected three Ready Pods labelled app=webapp, got Ready states: ${ready:-none}"

state=$(kd-deploy get deployment webapp -o 'jsonpath={.spec.replicas}|{.spec.template.spec.containers[0].image}|{.status.updatedReplicas}|{.status.availableReplicas}' 2>&1) ||
  fail "cannot read Deployment webapp: $state"
[[ $state == "3|$initial|3|3" ]] ||
  fail "expected 3 replicas of $initial, all updated and available (replicas|image|updated|available), got $state"
echo 'PASS: webapp runs three available replicas of nginx 1.30.8.'

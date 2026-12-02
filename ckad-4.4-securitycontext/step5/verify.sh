#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

old_pod=$(kd-sc -n sc-lab get pod root-refused --ignore-not-found -o name 2>&1) ||
  fail "cannot check for the old Pod root-refused: $old_pod"
[[ -z $old_pod ]] || fail "delete root-refused before continuing, found $old_pod"
settings=$(kd-sc -n sc-lab get pod nonroot-ok -o 'jsonpath={.spec.securityContext.runAsNonRoot}|{.spec.securityContext.runAsUser}|{.spec.securityContext.runAsGroup}|{.spec.containers[0].securityContext.runAsGroup}' 2>&1) ||
  fail "cannot read Pod nonroot-ok: $settings"
[[ $settings == 'true|1000||' ]] || fail "expected runAsNonRoot=true, runAsUser=1000 and no runAsGroup, got $settings"
identity=$(kd-sc -n sc-lab exec nonroot-ok -- timeout 20 id 2>&1) ||
  fail "cannot read the process identity in Pod nonroot-ok: $identity"
[[ $identity == 'uid=1000 gid='* ]] || fail "expected a process with UID 1000, got $identity"
echo "PASS: root-refused is gone and the replacement process reports $identity"

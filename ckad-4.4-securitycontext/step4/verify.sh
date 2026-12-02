#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

state=$(kd-sc -n sc-lab get pod root-refused -o 'jsonpath={.spec.securityContext.runAsNonRoot}|{.spec.securityContext.runAsUser}|{.spec.containers[0].securityContext.runAsUser}|{.status.containerStatuses[0].state.waiting.reason}|{.status.containerStatuses[0].state.waiting.message}' 2>&1) ||
  fail "cannot read Pod root-refused: $state"
case "$state" in
  'true|||CreateContainerConfigError|container has runAsNonRoot and image will run as root '*) ;;
  *) fail "expected the kubelet's root-image refusal under runAsNonRoot with no runAsUser, got $state" ;;
esac
uid=$(kd-sc -n sc-lab get pod root-refused -o 'jsonpath={.metadata.uid}' 2>&1) ||
  fail "cannot read the UID of Pod root-refused: $uid"
[[ -n $uid ]] || fail 'Pod root-refused has no UID'
events=$(kd-sc -n sc-lab get events --field-selector "involvedObject.uid=$uid,reason=Failed" \
  -o 'jsonpath={range .items[*]}{.message}{"\n"}{end}' 2>&1) ||
  fail "cannot read Failed events for Pod root-refused: $events"
grep -qF "Error: container has runAsNonRoot and image will run as root" <<<"$events" ||
  fail "missing the corresponding Failed event for Pod root-refused, got $events"
echo 'PASS: the API server admitted the Pod and the kubelet refused to start its root-image container.'

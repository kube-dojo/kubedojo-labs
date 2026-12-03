#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
good=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9

found=$(kd-pod get pod broken --ignore-not-found -o name 2>&1) || fail "cannot read Pod broken: $found"
[[ $found == pod/broken ]] || fail 'Pod broken does not exist in pod-lab'

state=$(kd-pod get pod broken -o 'jsonpath={.metadata.uid}|{.status.conditions[?(@.type=="Ready")].status}|{.spec.containers[0].image}' 2>&1) ||
  fail "cannot read Pod broken: $state"
IFS='|' read -r uid ready image <<<"$state"
[[ $ready == True && $image == "$good" ]] ||
  fail "expected broken Ready with image $good (Ready|image), got $ready|$image"

# The fix was in place only if this same Pod object, by UID, once failed to pull the bad tag.
events=$(kd-pod get events --field-selector "involvedObject.uid=$uid,reason=Failed" \
  -o 'jsonpath={range .items[*]}{.message}{"\n"}{end}' 2>&1) ||
  fail "cannot read the Failed events of Pod broken: $events"
[[ $events == *'Failed to pull image "nginx:1.30.8-does-not-exist"'* ]] ||
  fail 'this Pod broken never failed to pull nginx:1.30.8-does-not-exist, so its image was not fixed in place'
echo 'PASS: the same Pod broken failed to pull the bad tag, then ran the fixed image.'

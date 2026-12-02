#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

uid=$(kd-sc -n sc-lab exec rofs -- timeout 20 id -u 2>&1) ||
  fail "cannot read the process UID in Pod rofs: $uid"
[[ $uid == 0 ]] || fail "expected the BusyBox root process, got UID $uid"
kd-sc-refused 'touch: /probe: Read-only file system' kd-sc -n sc-lab exec rofs -- timeout 20 sh -c 'touch /probe && rm /probe' ||
  fail 'a root write to /probe did not produce the expected refusal'
# shellcheck disable=SC2016 # awk expands its own field references.
mount=$(kd-sc -n sc-lab exec rofs -- timeout 20 awk '$2 == "/" {print $4}' /proc/mounts 2>&1) ||
  fail "cannot read the root mount in Pod rofs: $mount"
[[ ,$mount, == *,ro,* ]] || fail "the root mount must show the ro option, got $mount"
setting=$(kd-sc -n sc-lab get pod rofs -o 'jsonpath={.spec.containers[0].securityContext.readOnlyRootFilesystem}' 2>&1) ||
  fail "cannot read the stored security context in Pod rofs: $setting"
[[ $setting == true ]] || fail "set readOnlyRootFilesystem to true, got $setting"
volume=$(kd-sc -n sc-lab get pod rofs -o 'jsonpath={.spec.containers[0].volumeMounts[?(@.name=="tmp")].mountPath}|{.spec.volumes[?(@.name=="tmp")].emptyDir}' 2>&1) ||
  fail "cannot read the tmp volume in Pod rofs: $volume"
[[ $volume == '/tmp|{}' ]] || fail "expected an emptyDir mounted at /tmp, got $volume"
# shellcheck disable=SC2016 # The probe variable belongs to the container shell.
written=$(kd-sc -n sc-lab exec rofs -- timeout 20 sh -c 'test -f /tmp/probe && probe=$(mktemp /tmp/kd-verify.XXXXXX) && rm -- "$probe"' 2>&1) ||
  fail "missing learner file /tmp/probe or a new write to /tmp failed: $written"
echo 'PASS: the root mount refuses writes and the /tmp emptyDir accepts them.'

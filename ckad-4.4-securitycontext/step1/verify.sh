#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

identity=$(kd-sc -n sc-lab exec ids -- timeout 20 id 2>&1) ||
  fail "cannot read the process identity in Pod ids: $identity"
case $identity in
  'uid=1000 gid=3000 groups=2000,3000'|'uid=1000 gid=3000 groups=3000,2000') ;;
  *) fail "expected UID 1000, primary GID 3000 and groups 2000 and 3000, got $identity" ;;
esac
volume=$(kd-sc -n sc-lab get pod ids -o 'jsonpath={.spec.securityContext.fsGroup}|{.spec.containers[0].volumeMounts[?(@.name=="data")].mountPath}|{.spec.volumes[?(@.name=="data")].emptyDir}' 2>&1) ||
  fail "cannot read the data volume in Pod ids: $volume"
[[ $volume == '2000|/data|{}' ]] || fail "expected fsGroup 2000 and an emptyDir at /data, got $volume"
details=$(kd-sc -n sc-lab exec ids -- timeout 20 stat -c '%u %g %A %n' /data /data/probe 2>&1) ||
  fail "cannot read /data and the learner's /data/probe in Pod ids: $details"
[[ $details == $'0 2000 drwxrwsrwx /data\n1000 2000 -rw-r--r-- /data/probe' ]] ||
  fail "expected a setgid directory and a file owned by UID 1000, both with GID 2000, got $details"
echo 'PASS: Pod ids has the required process identity and its file inherits the volume group.'

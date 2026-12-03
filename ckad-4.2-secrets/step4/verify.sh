#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Behaviour first: what the container sees. The stored volume and mount come last.
ready=$(kd-sec wait --for=condition=Ready pod/secret-vol --timeout=30s 2>&1) ||
  fail "Pod secret-vol is not Ready: $ready"
modes=$(kd-sec exec secret-vol -- timeout 20 stat -c '%a %U %n' /secrets/..data/api-key /secrets/..data/db-password 2>&1) ||
  fail "cannot stat the Secret files in Pod secret-vol: $modes"
[[ $modes == $'400 root /secrets/..data/api-key\n400 root /secrets/..data/db-password' ]] ||
  fail "expected both files owned by root with mode 400, got: ${modes//$'\n'/; }"

mounts=$(kd-sec exec secret-vol -- timeout 20 grep ' /secrets ' /proc/mounts 2>&1) ||
  fail "cannot read the /secrets mount in Pod secret-vol: $mounts"
read -r _ point type options extra <<<"$mounts"
[[ $mounts != *$'\n'* && $point == /secrets && $type == tmpfs && $options =~ ^ro(,|$) && -n $extra ]] ||
  fail "expected one read-only tmpfs mount at /secrets, got: $mounts"

encoded=$(kd-sec get secret app-secret -o 'jsonpath={.data.api-key}' 2>&1) ||
  fail "cannot read key api-key of Secret app-secret: $encoded"
content=$(kd-sec exec secret-vol -- timeout 20 cat /secrets/api-key 2>&1) ||
  fail "cannot read /secrets/api-key in Pod secret-vol: $content"
[[ -n $encoded && $content == "$(printf '%s' "$encoded" | base64 -d)" ]] ||
  fail '/secrets/api-key in secret-vol does not hold the api-key value of app-secret'

kd-must-fail 'Read-only file system' kd-sec exec secret-vol -- timeout 20 sh -c 'echo changed >/secrets/api-key' >/dev/null ||
  fail 'the write to /secrets/api-key was not refused with "Read-only file system"'

# The kubelet mounts Secret volumes read-only even without the flag, so only the
# stored mount shows whether the requested readOnly: true was set.
stored=$(kd-sec get pod secret-vol -o 'jsonpath={.spec.volumes[?(@.name=="secrets")].secret.secretName}|{.spec.volumes[?(@.name=="secrets")].secret.defaultMode}|{.spec.containers[0].volumeMounts[?(@.name=="secrets")].mountPath}|{.spec.containers[0].volumeMounts[?(@.name=="secrets")].readOnly}' 2>&1) ||
  fail "cannot read the secrets volume of Pod secret-vol: $stored"
# defaultMode is stored as the decimal 256, the value of octal 0400.
[[ $stored == 'app-secret|256|/secrets|true' ]] ||
  fail "expected app-secret mounted read-only at /secrets with defaultMode 0400 (stored as 256), got $stored"
echo 'PASS: secret-vol mounts app-secret read-only on tmpfs with mode 400 files.'

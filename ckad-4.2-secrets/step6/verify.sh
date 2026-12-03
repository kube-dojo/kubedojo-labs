#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

env_ref=$(kd-sec get pod secret-broken -o 'jsonpath={.spec.containers[0].env[?(@.name=="MISSING_VALUE")].valueFrom.secretKeyRef.name}|{.spec.containers[0].env[?(@.name=="MISSING_VALUE")].valueFrom.secretKeyRef.key}' 2>&1) ||
  fail "cannot read the MISSING_VALUE reference of Pod secret-broken: $env_ref"
[[ $env_ref == 'app-secret|missing-key' ]] ||
  fail "expected MISSING_VALUE to reference key missing-key of app-secret, got $env_ref"
vol_ref=$(kd-sec get pod secret-broken-vol -o 'jsonpath={.spec.volumes[?(@.name=="cfg")].secret.secretName}|{.spec.volumes[?(@.name=="cfg")].secret.items[*].key}' 2>&1) ||
  fail "cannot read the cfg volume of Pod secret-broken-vol: $vol_ref"
[[ $vol_ref == 'app-secret|missing-key' ]] ||
  fail "expected the cfg volume to list key missing-key of app-secret, got $vol_ref"
key=$(kd-sec get secret app-secret -o 'jsonpath={.data.missing-key}' 2>&1) ||
  fail "cannot read Secret app-secret: $key"
[[ -z $key ]] || fail 'app-secret has a missing-key key, so neither reference is broken'

waited=$(kd-sec wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError \
  pod/secret-broken --timeout=30s 2>&1) ||
  fail "Pod secret-broken did not report CreateContainerConfigError: $waited"
message=$(kd-sec get pod secret-broken -o 'jsonpath={.status.containerStatuses[0].state.waiting.message}' 2>&1) ||
  fail "cannot read the waiting message of Pod secret-broken: $message"
[[ $message == "couldn't find key missing-key in Secret secret-lab/app-secret" ]] ||
  fail "expected the missing-key waiting message on secret-broken, got: $message"

state=$(kd-sec get pod secret-broken-vol -o 'jsonpath={.status.phase}|{.status.containerStatuses[0].state.running}' 2>&1) ||
  fail "cannot read the status of Pod secret-broken-vol: $state"
[[ $state == 'Pending|' ]] || fail "expected secret-broken-vol Pending with no running container, got $state"
mounts=$(kd-sec-events secret-broken-vol FailedMount 2>&1) ||
  fail "secret-broken-vol has no FailedMount event: $mounts"
grep -q 'references non-existent secret key: missing-key$' <<<"$mounts" ||
  fail "expected a FailedMount event that names missing-key, got: ${mounts//$'\n'/; }"
echo 'PASS: both broken references fail with the reason that names missing-key.'

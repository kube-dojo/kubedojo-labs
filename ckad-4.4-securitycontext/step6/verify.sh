#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

profile=$(kd-sc get namespace sc-restricted -o 'jsonpath={.metadata.labels.pod-security\.kubernetes\.io/enforce}' 2>&1) ||
  fail "cannot read enforcement label for sc-restricted: $profile"
[[ $profile == restricted ]] || fail "expected the Restricted enforcement label, got $profile"

kd-sc-restricted <<'YAML' || fail 'the API server did not give the expected Restricted refusal'
apiVersion: v1
kind: Pod
metadata:
  name: half-hardened
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML
half_pod=$(kd-sc -n sc-restricted get pod half-hardened --ignore-not-found -o name 2>&1) ||
  fail "cannot check for stored Pod half-hardened: $half_pod"
[[ -z $half_pod ]] || fail "expected the dry-run candidate to be absent, got $half_pod"

settings=$(kd-sc -n sc-restricted get pod restricted-ok -o 'jsonpath={.spec.securityContext.runAsNonRoot}|{.spec.securityContext.runAsUser}|{.spec.securityContext.runAsGroup}|{.spec.securityContext.seccompProfile.type}|{.spec.containers[0].securityContext.allowPrivilegeEscalation}|{.spec.containers[0].securityContext.readOnlyRootFilesystem}|{.spec.containers[0].securityContext.capabilities.drop}|{.spec.containers[0].volumeMounts[?(@.name=="tmp")].mountPath}|{.spec.volumes[?(@.name=="tmp")].emptyDir}' 2>&1) ||
  fail "cannot read the security context and tmp volume in restricted-ok: $settings"
[[ $settings == 'true|1000|3000|RuntimeDefault|false|true|["ALL"]|/tmp|{}' ]] ||
  fail "deploy the requested Restricted settings, read-only root and /tmp emptyDir. Observed $settings"
identity=$(kd-sc -n sc-restricted exec restricted-ok -- timeout 20 id 2>&1) ||
  fail "cannot read the process identity in restricted-ok: $identity"
[[ $identity == 'uid=1000 gid=3000 groups=3000' ]] || fail "expected UID 1000 and GID 3000, got $identity"
status=$(kd-sc -n sc-restricted exec restricted-ok -- timeout 20 grep -E '^(CapEff|NoNewPrivs|Seccomp):' /proc/1/status 2>&1) ||
  fail "cannot read PID 1 status in restricted-ok: $status"
if ! grep -Eq '^CapEff:[[:space:]]+0000000000000000$' <<<"$status" ||
   ! grep -Eq '^NoNewPrivs:[[:space:]]+1$' <<<"$status" ||
   ! grep -Eq '^Seccomp:[[:space:]]+2$' <<<"$status"; then
  fail "expected no effective capabilities, NoNewPrivs 1 and Seccomp 2. Observed $status"
fi
echo 'PASS: Restricted refuses the half-hardened Pod and the compliant process has the requested sandbox.'

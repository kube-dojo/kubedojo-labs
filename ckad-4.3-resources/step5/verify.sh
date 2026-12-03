#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec

# Behaviour first: what admission stored and what it refuses. The policy objects come last.
pods=$(kd-res get pods --namespace res-policy -o name 2>&1) || fail "cannot list the Pods in res-policy: $pods"
[[ $pods == pod/defaulted ]] || fail "expected only Pod defaulted in res-policy, got: ${pods//$'\n'/ }"
stored=$(kd-res get pod defaulted --namespace res-policy -o 'jsonpath={.spec.containers[0].name}|{.spec.containers[0].resources}|{.status.qosClass}|{.metadata.annotations.kubernetes\.io/limit-ranger}' 2>&1) ||
  fail "cannot read Pod defaulted: $stored"
IFS='|' read -r container resources qos annotation <<<"$stored"
[[ $container == defaulted && $qos == Burstable &&
   $resources == '{"limits":{"cpu":"200m","memory":"64Mi"},"requests":{"cpu":"100m","memory":"32Mi"}}' ]] ||
  fail "expected container defaulted with the LimitRange defaults and QoS Burstable, got $stored"
# Only admission defaulting writes this annotation; resources typed into the manifest do not.
[[ $annotation == 'LimitRanger plugin set: '*'container defaulted'* ]] ||
  fail "expected the LimitRanger annotation on defaulted, got: ${annotation:-none}"

# Repeat both refused creations as server-side dry runs, so nothing is stored if one is admitted.
kd-must-fail 'pods "too-large" is forbidden: maximum memory usage per Container is 128Mi, but limit is 256Mi' \
  kd-res apply --namespace res-policy --dry-run=server -f - >/dev/null <<EOF ||
apiVersion: v1
kind: Pod
metadata:
  name: too-large
spec:
  containers:
  - name: app
    image: $image
    command: ['sleep', '3600']
    resources:
      limits:
        memory: 256Mi
EOF
  fail 'the LimitRange did not refuse a 256Mi memory limit with its maximum message'
kd-must-fail 'exceeded quota: compute-quota, requested: requests.memory=32Mi, used: requests.memory=32Mi, limited: requests.memory=48Mi' \
  kd-res run defaulted-2 --namespace res-policy --restart=Never --dry-run=server --image="$image" -- sleep 3600 >/dev/null ||
  fail 'the ResourceQuota did not refuse a second defaulted Pod with its exceeded-quota message'

limits=$(kd-res get limitrange container-defaults --namespace res-policy -o 'jsonpath={range .spec.limits[*]}{.type}|{.default.cpu}|{.default.memory}|{.defaultRequest.cpu}|{.defaultRequest.memory}|{.max.memory}{"\n"}{end}' 2>&1) ||
  fail "cannot read LimitRange container-defaults in res-policy: $limits"
[[ $limits == 'Container|200m|64Mi|100m|32Mi|128Mi' ]] ||
  fail "expected one Container limit with defaults 200m/64Mi, default requests 100m/32Mi and a 128Mi memory maximum, got: $limits"
quota=$(kd-res get resourcequota compute-quota --namespace res-policy -o 'jsonpath={.spec.hard.requests\.memory}|{.spec.hard.pods}|{.status.used.requests\.memory}|{.status.used.pods}' 2>&1) ||
  fail "cannot read ResourceQuota compute-quota in res-policy: $quota"
[[ $quota == '48Mi|5|32Mi|1' ]] ||
  fail "expected a 48Mi request and 5-Pod quota with 32Mi and one Pod used, got $quota"
echo 'PASS: the LimitRange defaulted and capped Pods, and the ResourceQuota refused the second one.'

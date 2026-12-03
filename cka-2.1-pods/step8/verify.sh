#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

found=$(kd-pod get pod quick --ignore-not-found -o name 2>&1) || fail "cannot read Pod quick: $found"
[[ $found == pod/quick ]] || fail 'Pod quick does not exist in pod-lab'
[[ -f $HOME/quick.yaml ]] || fail "the generated manifest $HOME/quick.yaml does not exist"

live=$(kd-pod get pod quick -o 'jsonpath={.status.conditions[?(@.type=="Ready")].status}|{.metadata.labels.app},{.metadata.labels.env}|{.spec.containers[0].ports[0].containerPort}|{.spec.containers[0].env[?(@.name=="MODE")].value}|{.spec.restartPolicy}' 2>&1) ||
  fail "cannot read Pod quick: $live"
[[ $live == 'True|web,test|80|drill|Always' ]] ||
  fail "expected quick Ready with labels app=web,env=test, port 80, MODE=drill and restartPolicy Always, got $live"

# The live object must come from the reviewed file: apply records it, and a
# diff of the file against the live Pod finds nothing to change.
applied=$(kd-pod get pod quick -o 'jsonpath={.metadata.annotations.kubectl\.kubernetes\.io/last-applied-configuration}' 2>&1) ||
  fail "cannot read the annotations of quick: $applied"
[[ -n $applied ]] || fail 'Pod quick was not created by kubectl apply from a manifest'
status=0
diff=$(kd-pod diff -f "$HOME/quick.yaml" 2>&1) || status=$?
(( status == 0 )) || fail "$HOME/quick.yaml does not describe the live Pod quick (kubectl diff exit $status): $diff"
echo 'PASS: quick runs from the generated and reviewed manifest.'

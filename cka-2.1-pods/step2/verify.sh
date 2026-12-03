#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Read the current state without waiting: before the step the Pod is not Ready.
ready=$(kd-pod get pod webapp -o 'jsonpath={.status.conditions[?(@.type=="Ready")].status}|{.status.containerStatuses[?(@.name=="web")].ready}|{.status.containerStatuses[?(@.name=="web")].restartCount}' 2>&1) ||
  fail "cannot read the conditions of Pod webapp: $ready"
[[ $ready == 'True|true|0' ]] ||
  fail "expected the Ready condition True, web ready and 0 restarts of web (Ready|web ready|restarts), got $ready"

# The probe's answer, fetched over the Pod's localhost from the sidecar.
probe=$(kd-pod exec webapp -c log-reader -- timeout 20 wget -qO- http://127.0.0.1/ready.html 2>&1) ||
  fail "GET /ready.html from the sidecar failed: $probe"
[[ $probe == ok ]] || fail "/ready.html returned '$probe', not ok"

stored=$(kd-pod get pod webapp -o 'jsonpath={.spec.containers[0].readinessProbe.httpGet.path}' 2>&1) ||
  fail "cannot read the readiness probe of web: $stored"
[[ $stored == /ready.html ]] || fail "the readiness probe asks for $stored, not /ready.html"
echo 'PASS: /ready.html answers ok, webapp is Ready and web never restarted.'

#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

found=$(kd-pod get pod webapp --ignore-not-found -o name 2>&1) || fail "cannot read Pod webapp: $found"
[[ $found == pod/webapp ]] || fail 'Pod webapp does not exist in pod-lab'

# Behaviour first: the container states and timestamps the kubelet recorded, never logs.
states=$(kd-pod get pod webapp -o 'jsonpath={.status.initContainerStatuses[?(@.name=="init-setup")].state.terminated.exitCode}|{.status.initContainerStatuses[?(@.name=="init-setup")].state.terminated.reason}|{.status.initContainerStatuses[?(@.name=="init-setup")].state.terminated.finishedAt}|{.status.initContainerStatuses[?(@.name=="log-reader")].started}|{.status.initContainerStatuses[?(@.name=="log-reader")].state.running.startedAt}|{.status.containerStatuses[?(@.name=="web")].started}|{.status.containerStatuses[?(@.name=="web")].state.running.startedAt}' 2>&1) ||
  fail "cannot read the container states of webapp: $states"
IFS='|' read -r code reason init_done sidecar_started sidecar_start web_started web_start <<<"$states"
[[ $code == 0 && $reason == Completed && -n $init_done ]] ||
  fail "init-setup has not terminated with exit 0 and reason Completed: $states"
[[ $sidecar_started == true && -n $sidecar_start ]] ||
  fail "log-reader is not running as an init container with restartPolicy Always (a native sidecar): $states"
[[ $web_started == true && -n $web_start ]] || fail "web has not started: $states"
# RFC 3339 timestamps in one format compare as text in time order.
[[ ! $sidecar_start < $init_done && ! $web_start < $sidecar_start ]] ||
  fail "start order is not init-setup, then log-reader, then web: $init_done, $sidecar_start, $web_start"

page=$(kd-pod exec webapp -c web -- timeout 20 cat /usr/share/nginx/html/index.html 2>&1) ||
  fail "cannot read the page init-setup wrote: $page"
[[ $page == 'Init complete' ]] || fail "index.html in web holds '$page', not 'Init complete'"

stored=$(kd-pod get pod webapp -o 'jsonpath={.spec.initContainers[*].name}|{.spec.initContainers[?(@.name=="log-reader")].restartPolicy}|{.spec.containers[*].name}' 2>&1) ||
  fail "cannot read the containers of webapp: $stored"
[[ $stored == 'init-setup log-reader|Always|web' ]] ||
  fail "expected init containers init-setup and log-reader (restartPolicy Always) and the regular container web, got $stored"

config=$(kd-pod get pod webapp -o 'jsonpath={.spec.terminationGracePeriodSeconds}|{.spec.containers[0].readinessProbe.httpGet.path}|{.spec.containers[0].readinessProbe.httpGet.port}|{.spec.containers[0].lifecycle.preStop.sleep.seconds}|{.spec.containers[0].volumeMounts[?(@.name=="shared")].mountPath} {.spec.containers[0].volumeMounts[?(@.name=="logs")].mountPath}|{.spec.initContainers[?(@.name=="log-reader")].volumeMounts[?(@.name=="logs")].mountPath}' 2>&1) ||
  fail "cannot read the configuration of web: $config"
[[ $config == '20|/ready.html|80|5|/usr/share/nginx/html /var/log/nginx|/logs' ]] ||
  fail "expected a 20-second grace period, a readiness probe for /ready.html on port 80, a 5-second preStop sleep and the shared and logs mounts, got $config"
echo 'PASS: init-setup completed before the log-reader sidecar started, and web started last.'

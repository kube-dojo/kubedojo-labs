#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

left=$(kd-res get pod memory-hog too-big --namespace res-lab --ignore-not-found -o name 2>&1) ||
  fail "cannot check for Pods memory-hog and too-big: $left"
[[ -z $left ]] || fail "delete the exercise Pods once their results are recorded. Still present: ${left//$'\n'/ }"

# Derive the expected refusal from the nodes: none may offer 1000 cores.
nodes=$(kd-res get nodes -o 'jsonpath={range .items[*]}{.metadata.name} {.status.allocatable.cpu}{"\n"}{end}' 2>&1) ||
  fail "cannot read the nodes' allocatable CPU: $nodes"
count=0
while read -r name cpu; do
  [[ -n $name ]] || continue
  count=$((count + 1))
  if [[ $cpu =~ ^([0-9]+)m$ ]]; then
    millicores=${BASH_REMATCH[1]}
  elif [[ $cpu =~ ^[0-9]+$ ]]; then
    millicores=$((cpu * 1000))
  else
    fail "cannot read the allocatable CPU of node $name: $cpu"
  fi
  ((millicores < 1000000)) || fail "node $name offers ${cpu} CPU, enough for a 1000-core request"
done <<<"$nodes"
((count > 0)) || fail 'the cluster lists no nodes'

events=$(kd-res-events too-big FailedScheduling 2>&1) ||
  fail "too-big has no FailedScheduling event: $events"
grep -q "^0/$count nodes are available: .*Insufficient cpu" <<<"$events" ||
  fail "expected a FailedScheduling message for 0/$count nodes with Insufficient cpu, got: ${events//$'\n'/; }"
echo 'PASS: the scheduler refused too-big for insufficient CPU and both exercise Pods are gone.'

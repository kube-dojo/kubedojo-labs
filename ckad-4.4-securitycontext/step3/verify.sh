#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

read_status() {
  local container=$1 status
  status=$(kd-sc -n sc-lab exec caps -c "$container" -- timeout 20 grep -E '^(Uid|CapEff|CapBnd|NoNewPrivs):' /proc/1/status 2>&1) ||
    fail "cannot read PID 1 status in $container: $status"
  read -r _ uid _ < <(grep '^Uid:' <<<"$status") || fail "missing Uid in $container"
  read -r _ effective < <(grep '^CapEff:' <<<"$status") || fail "missing CapEff in $container"
  read -r _ bounding < <(grep '^CapBnd:' <<<"$status") || fail "missing CapBnd in $container"
  read -r _ no_new_privs < <(grep '^NoNewPrivs:' <<<"$status") || fail "missing NoNewPrivs in $container"
}

read_status root-default
[[ $uid == 0 && $effective =~ ^[0-9a-f]{16}$ && $effective != 0000000000000000 && $bounding == "$effective" ]] ||
  fail "root-default should have a nonempty default mask in both sets, got UID $uid, CapEff $effective, CapBnd $bounding"
read_status root-drop-all
[[ $uid == 0 && $effective == 0000000000000000 && $bounding == "$effective" ]] ||
  fail "root-drop-all should have empty sets, got UID $uid, CapEff $effective, CapBnd $bounding"
read_status root-net-bind
[[ $uid == 0 && $effective == 0000000000000400 && $bounding == "$effective" ]] ||
  fail "root-net-bind should have only NET_BIND_SERVICE in both sets, got UID $uid, CapEff $effective, CapBnd $bounding"
read_status nonroot-net-bind
[[ $uid == 1000 && $effective == 0000000000000000 && $bounding == 0000000000000400 && $no_new_privs == 1 ]] ||
  fail "nonroot-net-bind should have UID 1000, no effective capability, only NET_BIND_SERVICE in the bounding set and NoNewPrivs 1. Got $uid, $effective, $bounding and $no_new_privs"
port_start=$(kd-sc -n sc-lab exec caps -c nonroot-net-bind -- timeout 20 cat /proc/sys/net/ipv4/ip_unprivileged_port_start 2>&1) ||
  fail "cannot read the low-port threshold: $port_start"
[[ $port_start =~ ^[0-9]+$ ]] || fail "expected a numeric low-port threshold, got $port_start"
printf 'PASS: root and non-root capabilities match the requested cases. Low-port threshold is %s.\n' "$port_start"

#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# The sidecar reads the file web writes, through the shared logs volume.
log=$(kd-pod exec webapp -c log-reader -- timeout 20 cat /logs/access.log 2>&1) ||
  fail "cannot read /logs/access.log in the log-reader sidecar: $log"
# nginx's combined format starts with the client address. Probe lines ask for /ready.html.
counts=$(awk 'index($0, "\"GET / HTTP/1.1\" 200") { if ($1 == "127.0.0.1") loop++; else net++ }
  END { printf "%d %d", loop, net }' <<<"$log")
read -r loopback network <<<"$counts"
(( loopback >= 1 )) || fail "the sidecar's log has no GET / answered 200 over localhost (127.0.0.1)"
(( network >= 1 )) || fail "the sidecar's log has no GET / answered 200 from another Pod over the Pod network"

kind=$(kd-pod exec webapp -c web -- timeout 20 sh -c 'if test -L /var/log/nginx/access.log; then echo link; elif test -f /var/log/nginx/access.log; then echo file; else echo missing; fi' 2>&1) ||
  fail "cannot inspect /var/log/nginx/access.log in web: $kind"
[[ $kind == file ]] || fail "web's /var/log/nginx/access.log is a $kind, not a regular file on the shared volume"
echo "PASS: the sidecar reads web's access log, with $loopback localhost and $network Pod-network requests for /."

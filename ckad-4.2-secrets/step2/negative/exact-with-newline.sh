#!/bin/bash
set -euo pipefail
# echo adds the newline that the exact key must not have.
files="$HOME/negative-files"
mkdir -p -- "$files"
printf '%s\n' 'lab-pass' >"$files/with-newline"
echo 'lab-pass' >"$files/exact"
kd-sec create secret generic newline-demo \
  --from-file=with-newline="$files/with-newline" \
  --from-file=exact="$files/exact"

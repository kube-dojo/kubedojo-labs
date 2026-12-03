#!/bin/bash
set -euo pipefail
# --from-literal cannot carry the newline that the with-newline key needs.
files="$HOME/negative-files"
mkdir -p -- "$files"
printf '%s' 'lab-pass' >"$files/exact"
kd-sec create secret generic newline-demo \
  --from-literal=with-newline='lab-pass' \
  --from-file=exact="$files/exact"

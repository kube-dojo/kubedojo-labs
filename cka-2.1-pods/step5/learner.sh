#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "webapp" deleted
start=$SECONDS &&
  kd-pod delete pod webapp --wait=false

# expect-exit: 0
# expect-output: ^pod/webapp condition met$
kd-pod wait pod/webapp --for=jsonpath='{.metadata.deletionGracePeriodSeconds}'=20 --timeout=5s

# expect-exit: 0
# expect-output: ^webapp\s+[0-2]/2\s+Terminating\s
kd-pod get pod webapp

# expect-exit: 0
# expect-output: ^pod/webapp condition met$
kd-pod wait --for=delete pod/webapp --timeout=90s

# expect-exit: 0
# expect-output: \Awebapp was deleted after \d+s, inside its 20-second grace period\.\n\Z
elapsed=$((SECONDS - start)) &&
  if ((elapsed < 5)); then
    echo "UNEXPECTED: the pod was gone after ${elapsed}s, before the 5-second preStop sleep could finish." >&2
    false
  else
    echo "webapp was deleted after ${elapsed}s, inside its 20-second grace period."
  fi

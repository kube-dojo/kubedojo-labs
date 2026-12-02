#!/bin/bash
# Step 7: Service web-lb has been removed. The Service list must be readable;
# an API error is unmet, never proof of absence.
# Exit 0 when met, 1 when not.
fail() { echo "FAIL: $*"; exit 1; }
names=$(kubectl -n services-lab get services -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list the Services in services-lab"
if grep -qx web-lb <<<"$names"; then fail "Service web-lb still exists; delete it"; fi
echo "PASS: web-lb is gone."
exit 0

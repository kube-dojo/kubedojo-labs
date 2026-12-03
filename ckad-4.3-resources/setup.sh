#!/bin/bash
set -euo pipefail

kubectl --request-timeout=95s wait --for=condition=Ready node --all --timeout=90s

cat > /usr/local/bin/kd-res <<'EOF'
#!/bin/bash
exec timeout 110 kubectl "$@"
EOF

# The module's matched-refusal helper: a refusal counts only when the command
# fails and its output names the expected reason.
cat > /usr/local/bin/kd-must-fail <<'EOF'
#!/bin/bash
if (( $# < 2 )) || [[ -z $1 ]]; then
  echo 'Usage: kd-must-fail TEXT COMMAND...' >&2
  exit 2
fi
expected=$1
shift
status=0
output=$("$@" 2>&1) || status=$?
if (( status == 0 )); then
  printf 'UNEXPECTED: the command succeeded:\n%s\n' "$output" >&2
  exit 1
fi
if [[ $output != *"$expected"* ]]; then
  printf 'UNEXPECTED: the command failed with exit %s without "%s":\n%s\n' "$status" "$expected" "$output" >&2
  exit 1
fi
printf 'Failed as expected: %s\n' "$output"
EOF

# The scheduler records an event after it acts. Wait for the first matching
# event in res-lab for a bounded time, and fail on a kubectl error instead of retrying it.
cat > /usr/local/bin/kd-res-events <<'EOF'
#!/bin/bash
if (( $# != 2 )) || [[ -z $1 || -z $2 ]]; then
  echo 'Usage: kd-res-events POD REASON' >&2
  exit 2
fi
pod=$1
reason=$2
for ((attempt = 1; attempt <= 30; attempt++)); do
  status=0
  output=$(timeout 10 kubectl --request-timeout=8s --namespace res-lab get events \
    --field-selector "involvedObject.kind=Pod,involvedObject.name=$pod,reason=$reason" \
    -o jsonpath='{range .items[*]}{.message}{"\n"}{end}' 2>&1) || status=$?
  if (( status != 0 )); then
    printf 'FAIL: cannot read %s events for Pod %s, kubectl exited %s: %s\n' "$reason" "$pod" "$status" "$output" >&2
    exit 1
  fi
  if [[ -n $output ]]; then
    printf '%s\n' "$output"
    exit 0
  fi
  sleep 1
done
printf 'FAIL: no %s event for Pod %s within 30 seconds\n' "$reason" "$pod" >&2
exit 1
EOF

chmod 0755 /usr/local/bin/kd-res /usr/local/bin/kd-must-fail /usr/local/bin/kd-res-events

for namespace in res-lab res-policy; do
  kubectl --request-timeout=10s create namespace "$namespace" --dry-run=client -o yaml |
    kubectl --request-timeout=10s apply -f -
  # Pods are refused until the namespace's default ServiceAccount exists.
  kubectl --request-timeout=65s --namespace "$namespace" wait --for=create serviceaccount/default --timeout=60s
done
echo 'Lab ready. Use res-lab for the first four steps and res-policy for the last step.'

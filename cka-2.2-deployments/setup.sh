#!/bin/bash
set -euo pipefail

kubectl --request-timeout=95s wait --for=condition=Ready node --all --timeout=90s

cat > /usr/local/bin/kd-deploy <<'EOF'
#!/bin/bash
exec timeout 110 kubectl --namespace deploy-lab "$@"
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

chmod 0755 /usr/local/bin/kd-deploy /usr/local/bin/kd-must-fail

kubectl --request-timeout=10s create namespace deploy-lab --dry-run=client -o yaml |
  kubectl --request-timeout=10s apply -f -
# Pods are refused until the namespace's default ServiceAccount exists.
kubectl --request-timeout=65s --namespace deploy-lab wait --for=create serviceaccount/default --timeout=60s
echo 'Lab ready. Use the deploy-lab namespace through kd-deploy.'

#!/bin/bash
set -euo pipefail

kubectl wait --for=condition=Ready node --all --timeout=90s

cat > /usr/local/bin/kd-sc <<'EOF'
#!/bin/bash
exec timeout 105 kubectl "$@"
EOF

cat > /usr/local/bin/kd-sc-refused <<'EOF'
#!/bin/bash
expected=$1
shift
status=0
output=$("$@" 2>&1) || status=$?
if [[ $status != 1 ||
      $'\n'$output$'\n' != *$'\n'"$expected"$'\n'* ||
      $output != *$'\ncommand terminated with exit code 1' ]]; then
  printf 'FAIL: expected a container exit 1 with %s, got kubectl exit %s\n%s\n' "$expected" "$status" "$output" >&2
  exit 1
fi
printf 'Refused as expected: %s\n' "$output"
EOF

# A successful server dry run can mean the admission cache has not seen the
# namespace label yet. Retry only that result. A different failure is final.
cat > /usr/local/bin/kd-sc-restricted <<'EOF'
#!/bin/bash
set -euo pipefail
manifest=$(cat)
for ((attempt = 1; attempt <= 10; attempt++)); do
  status=0
  output=$(timeout 8 kubectl --request-timeout=6s -n sc-restricted apply --dry-run=server -f - <<<"$manifest" 2>&1) || status=$?
  if [[ $status == 1 &&
        $output == *'Error from server (Forbidden):'* &&
        $output == *'pods "half-hardened" is forbidden: violates PodSecurity "restricted:latest"'* &&
        $output == *'allowPrivilegeEscalation != false'* &&
        $output == *'unrestricted capabilities'* &&
        $output == *'seccompProfile'* ]]; then
    printf 'Refused as expected: %s\n' "$output"
    exit 0
  fi
  if [[ $status != 0 || $output != *'pod/half-hardened created (server dry run)'* ]]; then
    printf 'FAIL: expected Restricted Pod Security to name all three missing controls, got exit %s\n%s\n' "$status" "$output" >&2
    exit 1
  fi
  if ((attempt < 10)); then sleep 1; fi
done
printf 'FAIL: Restricted Pod Security accepted the half-hardened Pod in a server dry run\n%s\n' "$output" >&2
exit 1
EOF

chmod 0755 /usr/local/bin/kd-sc /usr/local/bin/kd-sc-refused /usr/local/bin/kd-sc-restricted

kd-sc apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: sc-lab
  labels:
    pod-security.kubernetes.io/enforce: privileged
---
apiVersion: v1
kind: Namespace
metadata:
  name: sc-restricted
EOF
echo 'Lab ready. Use sc-lab for the first five steps and sc-restricted for the last step.'

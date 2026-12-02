#!/bin/bash
# Prepares cka-3.7-cni on the cluster the backend provides: the cni-lab
# namespace, the ConfigMap cni-facts (no data; steps 1, 2 and 5 record their
# answers in it) and two helpers. Idempotent: objects are applied and helper
# files rewritten; re-applying the ConfigMap never removes a key a step wrote,
# because apply only removes keys it applied before.
# The steps pull these images, pinned by tag as the renewed module pins them:
#   nginx:1.30   serves HTTP on port 80, so one request proves a path
#   busybox:1.36 ships ip, wget, nslookup and timeout for the client side
set -euo pipefail

kubectl wait --for=condition=Ready node --all --timeout=90s
# Step 4's lookups are single attempts: on a fresh cluster CoreDNS can still be
# starting, so wait, bounded, until its Deployment reports every replica ready.
kubectl -n kube-system rollout status deployment/coredns --timeout=90s

_seed_k_bashrc() {
  local home line
  for home in /root /home/ubuntu; do
    [ -d "$home" ] || continue
    touch "$home/.bashrc"
    for line in "$@"; do
      grep -qxF "$line" "$home/.bashrc" 2>/dev/null || echo "$line" >> "$home/.bashrc"
    done
  done
}
_seed_k_bashrc \
  'alias k=kubectl' \
  'source <(kubectl completion bash)' \
  'complete -o default -F __start_kubectl k'

# kd-ok <command...>: runs the command and prints PASS only when it exits 0;
# otherwise prints FAIL with the exit status and fails, so a failed kubectl
# call can never look like a passed test.
cat > /usr/local/bin/kd-ok <<'EOF'
#!/bin/bash
[ $# -gt 0 ] || { echo 'usage: kd-ok <command...>' >&2; exit 2; }
"$@"
rc=$?
if [ "$rc" -eq 0 ]; then
  echo "PASS: $*"
  exit 0
fi
echo "FAIL (exit $rc): $*" >&2
exit 1
EOF

# kd-retry <command...>: repeats the command every 2 seconds for about 30
# seconds until it exits 0, for state a controller applies after the command
# that requested it returns; the last attempt is reported through kd-ok.
cat > /usr/local/bin/kd-retry <<'EOF'
#!/bin/bash
[ $# -gt 0 ] || { echo 'usage: kd-retry <command...>' >&2; exit 2; }
for _ in $(seq 15); do
  if "$@" >/dev/null 2>&1; then
    echo "PASS: $*"
    exit 0
  fi
  sleep 2
done
exec kd-ok "$@"
EOF
chmod 0755 /usr/local/bin/kd-ok /usr/local/bin/kd-retry

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: cni-lab
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: cni-facts
  namespace: cni-lab
EOF

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespace cni-lab, ConfigMap cni-facts, helpers kd-ok and kd-retry."

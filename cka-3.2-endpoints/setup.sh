#!/bin/bash
# Prepares cka-3.2-endpoints on the cluster the backend provides:
# the endpoints-lab namespace, the web Deployment (nginx:1.30, three replicas,
# a readiness probe you can fail by hand), the client Pod (busybox:1.36) and
# four helpers. Idempotent: objects are applied and helper files rewritten.
# Images, pinned by tag as the renewed module pins them:
#   nginx:1.30   serves a page with a recognizable <title> on port 80 and ships
#                the sh, test, touch and rm commands the readiness probe uses
#   busybox:1.36 is a minimal client with wget and nslookup
set -euo pipefail

kubectl wait --for=condition=Ready node --all --timeout=90s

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

# kd-wait <expected output> <command...>: runs the command every 2 seconds for
# about a minute and passes only when it exits 0 and its output equals the
# expected text exactly; a failing command never passes, even for empty text.
cat > /usr/local/bin/kd-wait <<'EOF'
#!/bin/bash
want=${1?usage: kd-wait <expected output> <command...>}
shift
[ $# -gt 0 ] || { echo 'usage: kd-wait <expected output> <command...>' >&2; exit 2; }
for _ in $(seq 30); do
  if out=$("$@" 2>/dev/null) && [ "$out" = "$want" ]; then
    echo "PASS: $want"
    exit 0
  fi
  sleep 2
done
out=$("$@")
rc=$?
echo "FAIL: expected '$want', got exit $rc and output '$out': $*" >&2
exit 1
EOF

# kd-count <command...>: prints how many words the command's output has; fails
# when the command fails, so an error never counts as zero.
cat > /usr/local/bin/kd-count <<'EOF'
#!/bin/bash
out=$("$@") || exit 1
wc -w <<<"$out" | tr -d ' '
EOF

# kd-title <service>: fetches the Service's page once from the client Pod and
# prints the <title> line; a refused or timed-out request prints nothing and fails.
cat > /usr/local/bin/kd-title <<'EOF'
#!/bin/bash
page=$(kubectl -n endpoints-lab exec client -- wget -qO- -T 2 "http://${1:?usage: kd-title <service>}") || exit 1
grep -o '<title>.*</title>' <<<"$page"
EOF

# kd-dns-count <service>: counts the Pod addresses BusyBox nslookup prints for
# the Service's full name. nslookup's exit status is not a reliable success
# signal, so the helper fails only when kubectl exec prints nothing.
cat > /usr/local/bin/kd-dns-count <<'EOF'
#!/bin/bash
out=$(kubectl -n endpoints-lab exec client -- nslookup "${1:?usage: kd-dns-count <service>}.endpoints-lab.svc.cluster.local" 2>/dev/null)
[ -n "$out" ] || exit 1
grep -c '^Address: [0-9.]*$' <<<"$out"
EOF
chmod 0755 /usr/local/bin/kd-wait /usr/local/bin/kd-count /usr/local/bin/kd-title /usr/local/bin/kd-dns-count

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: endpoints-lab
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: endpoints-lab
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: nginx
        image: nginx:1.30
        ports:
        - containerPort: 80
        readinessProbe:
          exec:
            command: ["sh", "-c", "test ! -e /tmp/drain"]
          periodSeconds: 2
          failureThreshold: 1
---
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: endpoints-lab
spec:
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
EOF
kubectl -n endpoints-lab wait --for=condition=Available deployment/web --timeout=90s
kubectl -n endpoints-lab wait --for=condition=Ready pod/client --timeout=90s

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespace endpoints-lab, Deployment web, Pod client."

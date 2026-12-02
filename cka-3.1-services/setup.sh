#!/bin/bash
# Prepares cka-3.1-services on the cluster the backend provides:
# the services-lab namespace, the web Deployment (nginx:1.30, two replicas,
# container port named http), the client Pod (busybox:1.36) and three helpers.
# Idempotent: objects are applied and helper files rewritten with the same content.
# Images, pinned by tag as the renewed module pins them:
#   nginx:1.30   serves a page whose <title> line proves which backend answered
#   busybox:1.36 provides wget and nslookup in the client with no extra install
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

# kd-wait-ready <service> <count>: passes only when the EndpointSlice query
# succeeds, at least one slice exists and exactly <count> endpoints are ready.
cat > /usr/local/bin/kd-wait-ready <<'EOF'
#!/bin/bash
svc=${1:?usage: kd-wait-ready <service> <ready endpoints>} want=${2:?usage: kd-wait-ready <service> <ready endpoints>}
rc=none count=none
for _ in $(seq 30); do
  if out=$(kubectl -n services-lab get endpointslices -l "kubernetes.io/service-name=$svc" \
      -o jsonpath='{range .items[*]}{"slice\n"}{range .endpoints[*]}{.conditions.ready}{"\n"}{end}{end}'); then
    rc=0
    count=$(grep -cx true <<<"$out")
    if grep -qx slice <<<"$out" && [ "$count" -eq "$want" ]; then
      echo "PASS: $svc has $want ready endpoints"
      exit 0
    fi
  else
    rc=$?
  fi
  sleep 2
done
echo "FAIL: $svc did not reach $want ready endpoints (last kubectl exit $rc, last ready count $count)" >&2
exit 1
EOF

# kd-title <url>: fetches the URL from the client Pod and prints the page title.
# It retries for about 30 seconds because kube-proxy programs a new Service
# shortly after the API accepts it; a failed or refused request never prints a title.
cat > /usr/local/bin/kd-title <<'EOF'
#!/bin/bash
url=${1:?usage: kd-title <url>}
for _ in $(seq 15); do
  if page=$(kubectl -n services-lab exec client -- wget -qO- -T 2 "$url" 2>/dev/null) &&
      title=$(grep -o '<title>.*</title>' <<<"$page"); then
    echo "$title"
    exit 0
  fi
  sleep 2
done
echo "FAIL: no page title from $url" >&2
exit 1
EOF

# kd-lookup <name>: runs BusyBox nslookup in the client Pod and prints its output
# and the number of answer addresses. BusyBox nslookup's exit status is not a
# reliable success signal, so the helper fails only when kubectl exec prints nothing.
cat > /usr/local/bin/kd-lookup <<'EOF'
#!/bin/bash
name=${1:?usage: kd-lookup <name>}
out=$(kubectl -n services-lab exec client -- nslookup "$name" 2>&1)
if [ -z "$out" ]; then
  echo "FAIL: no output from nslookup $name" >&2
  exit 1
fi
printf '%s\n' "$out"
echo "answers: $(grep -c '^Address: [0-9.]*$' <<<"$out")"
EOF
chmod 0755 /usr/local/bin/kd-wait-ready /usr/local/bin/kd-title /usr/local/bin/kd-lookup

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: services-lab
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: services-lab
spec:
  replicas: 2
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
        - name: http
          containerPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: services-lab
spec:
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
EOF
kubectl -n services-lab wait --for=condition=Available deployment/web --timeout=90s
kubectl -n services-lab wait --for=condition=Ready pod/client --timeout=90s

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespace services-lab, Deployment web, Pod client."

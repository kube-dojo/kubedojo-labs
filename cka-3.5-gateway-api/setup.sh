#!/bin/bash
# Prepares cka-3.5-gateway-api on the cluster the backend provides:
# - the namespaces infra (the Gateway), team-a (routes, three backends and the
#   client) and team-b (one shared backend); setup never labels team-a, because
#   admitting it to the Gateway is part of step 3;
# - the backends web, api-v1 and api-v2 in team-a and catalog in team-b, each a
#   Deployment and a Service on port 80 that answers every request with its own
#   name, and the client Pod in team-a;
# - the helpers kd-wait, kd-route, kd-curl and kd-http.
# It installs no Gateway API and no controller: step 1 reads what the cluster
# has and installs them. Idempotent: objects are applied, helpers rewritten.
# Images, pinned by tag as the renewed module pins them (no publisher digest):
#   nginx:1.30             renders /etc/nginx/templates/*.template with the
#                          container's environment at start-up, so one template
#                          makes each backend answer with its own name
#   curlimages/curl:8.23.0 sets the Host header, extra headers and a status-code
#                          readout in one command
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

# kd-route <namespace> <route> <condition> <status> <reason>: reads the
# condition of the HTTPRoute's first parent every 2 seconds for about a minute
# and passes only when kubectl succeeds and prints exactly that status and
# reason; a failed kubectl call never counts as a match.
cat > /usr/local/bin/kd-route <<'EOF'
#!/bin/bash
usage='usage: kd-route <namespace> <route> <condition> <status> <reason>'
[ $# -eq 5 ] || { echo "$usage" >&2; exit 2; }
ns=$1 route=$2 cond=$3 want="$4 $5" out=''
path="{.status.parents[0].conditions[?(@.type==\"$cond\")].status} {.status.parents[0].conditions[?(@.type==\"$cond\")].reason}"
for _ in $(seq 30); do
  if out=$(kubectl get httproute "$route" -n "$ns" -o jsonpath="$path" 2>/dev/null) && [ "$out" = "$want" ]; then
    echo "PASS $ns/$route $cond: $out"
    exit 0
  fi
  sleep 2
done
echo "FAIL: $ns/$route $cond: expected '$want', last output '$out'" >&2
exit 1
EOF

# kd-curl <host> <path> [curl arguments]: sends one request from the client Pod
# to the address of Gateway infra/web-gw with that Host header and prints the
# body followed by the status code in brackets, such as "web [200]". It fails
# when the Gateway has no address or curl fails.
cat > /usr/local/bin/kd-curl <<'EOF'
#!/bin/bash
[ $# -ge 2 ] || { echo 'usage: kd-curl <host> <path> [curl arguments]' >&2; exit 2; }
host=$1 path=$2
shift 2
addr=$(kubectl get gateway web-gw -n infra -o jsonpath='{.status.addresses[0].value}') || exit 1
[ -n "$addr" ] || { echo 'kd-curl: Gateway infra/web-gw has no address yet' >&2; exit 1; }
exec kubectl exec client -n team-a -- curl -sS --max-time 5 -w ' [%{http_code}]' \
  -H "Host: $host" "$@" "http://$addr$path"
EOF

# kd-http '<expected output>' <host> <path> [curl arguments]: repeats kd-curl
# every 2 seconds for about 30 seconds, because the controller programs Envoy
# shortly after the API accepts a change; passes only when the request exits 0
# and its output equals the expected text exactly.
cat > /usr/local/bin/kd-http <<'EOF'
#!/bin/bash
[ $# -ge 3 ] || { echo "usage: kd-http '<expected output>' <host> <path> [curl arguments]" >&2; exit 2; }
want=$1 out='' rc=1
shift
for _ in $(seq 15); do
  out=$(kd-curl "$@" 2>/dev/null)
  rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then
    echo "PASS $*: $out"
    exit 0
  fi
  sleep 2
done
echo "FAIL: $*: expected '$want', got exit $rc and output '$out'" >&2
exit 1
EOF
chmod 0755 /usr/local/bin/kd-wait /usr/local/bin/kd-route /usr/local/bin/kd-curl /usr/local/bin/kd-http

backend() {  # backend <namespace> <name>
  cat <<EOF
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $2
  namespace: $1
spec:
  replicas: 1
  selector:
    matchLabels:
      app: $2
  template:
    metadata:
      labels:
        app: $2
    spec:
      containers:
      - name: nginx
        image: nginx:1.30
        env:
        - name: BACKEND_NAME
          value: $2
        ports:
        - containerPort: 80
        volumeMounts:
        - name: template
          mountPath: /etc/nginx/templates
      volumes:
      - name: template
        configMap:
          name: echo-template
---
apiVersion: v1
kind: Service
metadata:
  name: $2
  namespace: $1
spec:
  selector:
    app: $2
  ports:
  - port: 80
    targetPort: 80
EOF
}

template() {  # template <namespace>
  cat <<'EOF'
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: echo-template
EOF
  echo "  namespace: $1"
  cat <<'EOF'
data:
  default.conf.template: 'server { listen 80; location / { default_type text/plain; return 200 "${BACKEND_NAME}"; } }'
EOF
}

{
  cat <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: infra
---
apiVersion: v1
kind: Namespace
metadata:
  name: team-a
---
apiVersion: v1
kind: Namespace
metadata:
  name: team-b
EOF
  template team-a
  template team-b
  backend team-a web
  backend team-a api-v1
  backend team-a api-v2
  backend team-b catalog
  cat <<'EOF'
---
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: team-a
spec:
  containers:
  - name: curl
    image: curlimages/curl:8.23.0
    command: ["sleep", "86400"]
EOF
} | kubectl apply -f -

kubectl -n team-a wait --for=condition=Available deployment/web deployment/api-v1 deployment/api-v2 --timeout=90s
kubectl -n team-b wait --for=condition=Available deployment/catalog --timeout=60s
kubectl -n team-a wait --for=condition=Ready pod/client --timeout=60s

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespaces infra, team-a and team-b, backends web, api-v1, api-v2 and catalog, Pod client."

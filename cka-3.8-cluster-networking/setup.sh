#!/bin/bash
# Prepares cka-3.8-cluster-networking on the cluster the backend provides:
# the trace-lab namespace, the trace-backend Deployment (two replicas) behind
# the ClusterIP Service trace-svc, the netshoot client Pod, the control Pod the
# NetworkPolicy step uses as its allowed control, and five helpers.
# Idempotent: objects are applied and helper files rewritten.
# Images, pinned by tag as the renewed module pins them (no publisher digest):
#   nginx:1.30              the backend and the control: answers HTTP 200 on port 80
#   nicolaka/netshoot:v0.17 the client and the capture tool: curl, dig, tcpdump
#                           and conntrack, so no step installs packages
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

# kd-http ok|timeout <url>: one curl from the client Pod with a 5-second limit.
# ok needs exit 0 and HTTP 200; timeout needs curl's timeout exit 28 and the
# status 000 it prints when no response arrived. A failure of kubectl itself
# (missing Pod, unreachable API server) exits 1, so it never passes as either.
cat > /usr/local/bin/kd-http <<'EOF'
#!/bin/bash
want=${1:?usage: kd-http ok|timeout <url>}
url=${2:?usage: kd-http ok|timeout <url>}
case $want in ok|timeout) ;; *) echo 'kd-http: expected ok or timeout' >&2; exit 2 ;; esac
out=$(kubectl -n trace-lab exec client -- curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "$url")
rc=$?
if { [ "$want" = ok ] && [ "$rc" -eq 0 ] && [ "$out" = 200 ]; } ||
   { [ "$want" = timeout ] && [ "$rc" -eq 28 ] && [ "$out" = 000 ]; }; then
  echo "PASS $want: $url"
  exit 0
fi
echo "FAIL: expected $want, got exit $rc and HTTP status '$out': $url" >&2
exit 1
EOF

# kd-wait-http ok|timeout <url>: repeats kd-http every 2 seconds, up to ten
# attempts, for changes a controller applies after your command returns.
cat > /usr/local/bin/kd-wait-http <<'EOF'
#!/bin/bash
for _ in $(seq 9); do
  kd-http "$@" 2>/dev/null && exit 0
  sleep 2
done
kd-http "$@"
EOF

# kd-dns <name> <address>: runs dig with the search list in the client Pod and
# passes only when dig exits 0 and prints exactly the expected address.
cat > /usr/local/bin/kd-dns <<'EOF'
#!/bin/bash
name=${1:?usage: kd-dns <name> <address>}
want=${2:?usage: kd-dns <name> <address>}
out=$(kubectl -n trace-lab exec client -- dig +short +search +time=2 +tries=1 "$name")
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then
  echo "PASS dns: $name -> $out"
  exit 0
fi
echo "FAIL: expected $name -> '$want', got exit $rc and output '$out'" >&2
exit 1
EOF

# kd-wait-log <pod> <text>: reads the Pod's log in trace-lab every 2 seconds
# for about a minute and passes once it contains the text (a fixed string).
# A failed kubectl logs call counts as "not yet", never as a match.
cat > /usr/local/bin/kd-wait-log <<'EOF'
#!/bin/bash
pod=${1:?usage: kd-wait-log <pod> <text>}
text=${2:?usage: kd-wait-log <pod> <text>}
for _ in $(seq 30); do
  if log=$(kubectl -n trace-lab logs "$pod" 2>/dev/null) && grep -qF -- "$text" <<<"$log"; then
    echo "PASS log: $pod shows '$text'"
    exit 0
  fi
  sleep 2
done
echo "FAIL: $pod never showed '$text' within about 60 seconds" >&2
exit 1
EOF

# kd-dnat <namespace>/<service>: reads the node's Service translation for the
# mode this node actually runs and compares its DNAT targets with the Service's
# ready EndpointSlice addresses. It reads iptables rules when they carry the
# Service, otherwise the nftables table ip kube-proxy; ipvs mode and kube-proxy
# replacements keep no such rules, and the helper says so and fails.
cat > /usr/local/bin/kd-dnat <<'EOF'
#!/bin/bash
key=${1:?usage: kd-dnat <namespace>/<service>}
ns=${key%%/*}
svc=${key#*/}
[ -n "$ns" ] && [ -n "$svc" ] && [ "$ns/$svc" = "$key" ] || { echo 'usage: kd-dnat <namespace>/<service>' >&2; exit 2; }
asroot() { if [ "$(id -u)" = 0 ]; then "$@"; else sudo "$@"; fi; }
pattern="--comment \"?$ns/$svc([ :\"]|\$)"
if command -v iptables-save >/dev/null && rules=$(asroot iptables-save -t nat 2>/dev/null) &&
   grep -qE -- "$pattern" <<<"$rules"; then
  source=iptables
  targets=$(grep -E -- "$pattern" <<<"$rules" | grep -F -- '-j DNAT' |
    grep -oE -- '--to-destination [0-9.:]+' | cut -d' ' -f2 | sort | tr '\n' ' ')
elif command -v nft >/dev/null && table=$(asroot nft list table ip kube-proxy 2>/dev/null); then
  source=nftables
  # Endpoint chains are named endpoint-<hash>-<namespace>/<service>/<protocol>/<port name>__<address>/<port>.
  targets=$(awk -v re="^endpoint-[^-]+-$ns/$svc/" '
    $1 == "chain" { name = $2; gsub(/"/, "", name); inside = (name ~ re) }
    inside && /dnat to / { sub(/.*dnat to /, ""); print $1 }' <<<"$table" | sort | tr '\n' ' ')
else
  echo "FAIL: no iptables or nftables kube-proxy rules for $key on this node (ipvs mode, or a kube-proxy replacement)" >&2
  exit 1
fi
slice=$(kubectl -n "$ns" get endpointslice -l "kubernetes.io/service-name=$svc" \
  -o jsonpath='{range .items[*]}{range .endpoints[*]}{.addresses[0]} {.conditions.ready} {"\n"}{end}{end}') || {
  echo "FAIL: cannot read the EndpointSlices of $key" >&2; exit 1; }
port=$(kubectl -n "$ns" get endpointslice -l "kubernetes.io/service-name=$svc" -o jsonpath='{.items[0].ports[0].port}') || {
  echo "FAIL: cannot read the EndpointSlice port of $key" >&2; exit 1; }
slice=$(awk -v port="$port" '$2 == "true" {print $1 ":" port}' <<<"$slice" | sort | tr '\n' ' ')
echo "rules read from: $source"
echo "DNAT targets:  ${targets% }"
echo "EndpointSlice: ${slice% }"
if [ -n "$targets" ] && [ "$targets" = "$slice" ]; then
  echo "MATCH: one DNAT target per ready endpoint"
  exit 0
fi
echo "FAIL: the DNAT targets and the ready endpoints differ" >&2
exit 1
EOF
chmod 0755 /usr/local/bin/kd-http /usr/local/bin/kd-wait-http /usr/local/bin/kd-dns \
  /usr/local/bin/kd-wait-log /usr/local/bin/kd-dnat

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: trace-lab
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: trace-backend
  namespace: trace-lab
spec:
  replicas: 2
  selector:
    matchLabels:
      app: trace-backend
  template:
    metadata:
      labels:
        app: trace-backend
    spec:
      containers:
      - name: nginx
        image: nginx:1.30
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: trace-svc
  namespace: trace-lab
spec:
  selector:
    app: trace-backend
  ports:
  - port: 80
    targetPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: trace-lab
  labels:
    app: client
spec:
  containers:
  - name: netshoot
    image: nicolaka/netshoot:v0.17
    command: ["sleep", "86400"]
---
apiVersion: v1
kind: Pod
metadata:
  name: control
  namespace: trace-lab
  labels:
    app: control
spec:
  containers:
  - name: nginx
    image: nginx:1.30
    ports:
    - containerPort: 80
EOF
kubectl -n trace-lab wait --for=condition=Available deployment/trace-backend --timeout=90s
kubectl -n trace-lab wait --for=condition=Ready pod/client pod/control --timeout=90s
# On a fresh cluster the lab Pods can be Ready before cluster DNS answers, and
# step 1's lookups are single attempts: wait, bounded, for trace-svc's answer.
svc_ip=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}')
[ -n "$svc_ip" ]
for _ in $(seq 30); do
  kd-dns trace-svc.trace-lab.svc.cluster.local. "$svc_ip" >/dev/null 2>&1 && break
  sleep 2
done
kd-dns trace-svc.trace-lab.svc.cluster.local. "$svc_ip"

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespace trace-lab, Deployment trace-backend, Service trace-svc, Pods client and control."

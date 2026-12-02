#!/bin/bash
# Prepares cka-3.6-network-policies on the cluster the backend provides:
# the netpol-lab namespace, one Pod per tier (frontend, backend, database),
# the Service database in front of the database Pod, and three helpers.
# Idempotent: objects are applied and helper files rewritten.
# Image, pinned by tag as the renewed module pins it (no publisher-documented digest):
#   nginx:1.30-alpine serves HTTP on port 80, and its Alpine base ships the
#                     BusyBox wget, nslookup and timeout commands, so every
#                     Pod is both a server and a test client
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

# kd-expect <succeeds|fails> <pod> <command...>: runs the command inside the Pod
# in netpol-lab under a 4-second timeout and passes only when kubectl exec
# itself exits 0 and the Pod reports the expected outcome. The Pod prints
# "succeeds" or "fails" from the command's exit status, so a failed kubectl
# call never passes as "fails". A missing timeout or command prints
# "missing-tool", which matches neither expectation.
cat > /usr/local/bin/kd-expect <<'EOF'
#!/bin/bash
usage='usage: kd-expect <succeeds|fails> <pod> <command...>'
want=${1:?$usage}
pod=${2:?$usage}
shift 2
[ $# -gt 0 ] || { echo "$usage" >&2; exit 2; }
case $want in succeeds|fails) ;; *) echo "$usage" >&2; exit 2 ;; esac
out=$(kubectl -n netpol-lab exec "$pod" -- sh -c 'command -v timeout >/dev/null && command -v "$1" >/dev/null ||
  { echo missing-tool; exit 0; }; if timeout 4 "$@" >/dev/null 2>&1; then echo succeeds; else echo fails; fi' probe "$@")
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then
  echo "PASS $want: $pod: $*"
  exit 0
fi
echo "FAIL: expected $want, got exit $rc and output '$out': $pod: $*" >&2
exit 1
EOF

# kd-dns <succeeds|fails> <pod> <name>: looks the name up with nslookup inside
# the Pod under a 4-second timeout. BusyBox nslookup's exit status is not a
# reliable success signal, so the Pod judges the answer instead: "succeeds"
# when nslookup printed an IPv4 answer line, "fails" otherwise. A failed
# kubectl call never passes as "fails".
cat > /usr/local/bin/kd-dns <<'EOF'
#!/bin/bash
usage='usage: kd-dns <succeeds|fails> <pod> <name>'
want=${1:?$usage}
pod=${2:?$usage}
name=${3:?$usage}
case $want in succeeds|fails) ;; *) echo "$usage" >&2; exit 2 ;; esac
out=$(kubectl -n netpol-lab exec "$pod" -- sh -c 'command -v timeout >/dev/null && command -v nslookup >/dev/null ||
  { echo missing-tool; exit 0; }; answer=$(timeout 4 nslookup "$1" 2>&1); if printf "%s\n" "$answer" |
  grep -q "^Address: [0-9][0-9.]*$"; then echo succeeds; else echo fails; fi' probe "$name")
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then
  echo "PASS $want: $pod: nslookup $name"
  exit 0
fi
echo "FAIL: expected $want, got exit $rc and output '$out': $pod: nslookup $name" >&2
exit 1
EOF

# kd-wait <command...>: repeats a kd-expect or kd-dns check every 2 seconds for
# about 30 seconds, because the network plugin applies a policy change after
# kubectl apply returns. Passes on the first passing attempt; otherwise the
# last attempt's FAIL line is printed and the status is 1.
cat > /usr/local/bin/kd-wait <<'EOF'
#!/bin/bash
[ $# -gt 0 ] || { echo 'usage: kd-wait <command...>' >&2; exit 2; }
for _ in $(seq 14); do
  if out=$("$@" 2>/dev/null); then
    echo "$out"
    exit 0
  fi
  sleep 2
done
"$@" || exit 1
EOF
chmod 0755 /usr/local/bin/kd-expect /usr/local/bin/kd-dns /usr/local/bin/kd-wait

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: netpol-lab
---
apiVersion: v1
kind: Pod
metadata:
  name: frontend
  namespace: netpol-lab
  labels:
    tier: frontend
spec:
  containers:
  - name: frontend
    image: nginx:1.30-alpine
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: backend
  namespace: netpol-lab
  labels:
    tier: backend
spec:
  containers:
  - name: backend
    image: nginx:1.30-alpine
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: database
  namespace: netpol-lab
  labels:
    tier: database
spec:
  containers:
  - name: database
    image: nginx:1.30-alpine
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: database
  namespace: netpol-lab
spec:
  selector:
    tier: database
  ports:
  - port: 80
    targetPort: 80
EOF
kubectl -n netpol-lab wait --for=condition=Ready pod/frontend pod/backend pod/database --timeout=90s
# On a fresh cluster the lab Pods can be Ready before cluster DNS answers, and
# step 1's baseline lookup is a single attempt: wait, bounded, for the answer.
kd-wait kd-dns succeeds backend database.netpol-lab.svc.cluster.local

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespace netpol-lab, Pods frontend, backend and database, Service database."

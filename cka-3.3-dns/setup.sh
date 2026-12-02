#!/bin/bash
# Prepares cka-3.3-dns on the cluster the backend provides:
# - records the cluster's original CoreDNS Corefile once, read-only, so the
#   restore step can be checked against the configuration you started with;
# - the namespaces dns-lab and dns-other, each with the same web Deployment and
#   Service; the headless Service web-headless and the ExternalName Service
#   api-alias in dns-lab; the client Pod in dns-lab;
# - the helper kd-coredns.
# Idempotent: objects are applied, helper files rewritten, the original Corefile
# recorded only when no record exists yet.
# Every Pod uses registry.k8s.io/e2e-test-images/agnhost:2.39, the image of the
# Kubernetes DNS debugging guide: it carries BIND dig and nslookup plus curl,
# and its netexec mode serves HTTP. It is pinned by tag because its publisher
# documents the tag, not a digest.
set -euo pipefail

kubectl wait --for=condition=Ready node --all --timeout=90s
kubectl -n kube-system rollout status deployment/coredns --timeout=90s

record=/var/lib/kubedojo/cka-3.3-dns/Corefile.original
if [ ! -s "$record" ]; then
  mkdir -p "${record%/*}"
  kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' > "$record.tmp"
  [ -s "$record.tmp" ]
  chmod 0444 "$record.tmp"
  mv "$record.tmp" "$record"
fi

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

# kd-coredns <first|every> <name> <expected answer> <seconds>
# Asks every Ready, non-terminating CoreDNS Pod directly, by its own Pod IP,
# from the client Pod. Each replica reloads its Corefile on its own timer, so a
# query through the kube-dns Service can be answered by a replica that already
# reloaded while another has not: only a per-replica check proves "every".
# "first" passes once at least one replica gives the expected answer; "every"
# once all of them do and their number equals the Deployment's replicas.
# An empty expected answer means "no address", as for a name that does not exist.
cat > /usr/local/bin/kd-coredns <<'EOF'
#!/bin/bash
mode=${1:?usage: kd-coredns <first|every> <name> <expected answer> <seconds>}
name=${2:?usage: kd-coredns <first|every> <name> <expected answer> <seconds>}
want=${3?usage: kd-coredns <first|every> <name> <expected answer> <seconds>}
limit=${4:?usage: kd-coredns <first|every> <name> <expected answer> <seconds>}
case $mode in first|every) ;; *) echo "kd-coredns: mode must be first or every" >&2; exit 2 ;; esac
start=$SECONDS
while :; do
  table="" total=0 match=0 replicas=unknown
  if replicas=$(kubectl -n kube-system get deployment coredns -o jsonpath='{.spec.replicas}') &&
      pods=$(kubectl -n kube-system get pods -l k8s-app=kube-dns -o jsonpath='{range .items[*]}{.metadata.name} ready={.status.conditions[?(@.type=="Ready")].status} ip={.status.podIP} deleting={.metadata.deletionTimestamp}{"\n"}{end}'); then
    while read -r pod ready ip deleting; do
      [ "$ready" = ready=True ] && [ "$deleting" = deleting= ] && [ "$ip" != ip= ] || continue
      total=$((total + 1))
      if answer=$(kubectl -n dns-lab exec client -- dig +short +time=2 +tries=2 "@${ip#ip=}" "$name" 2>/dev/null); then
        [ "$answer" = "$want" ] && match=$((match + 1))
        table+="  $pod ${ip#ip=}: ${answer:-(no address)}"$'\n'
      else
        table+="  $pod ${ip#ip=}: (no reply)"$'\n'
      fi
    done <<<"$pods"
  fi
  if [ "$total" -gt 0 ] && [ "$total" = "$replicas" ] &&
      { { [ "$mode" = first ] && [ "$match" -ge 1 ]; } || [ "$match" -eq "$total" ]; }; then
    echo "PASS after $((SECONDS - start))s: $match of $total CoreDNS replicas answer $name with '${want:-(no address)}'"
    printf '%s' "$table"
    exit 0
  fi
  if [ $((SECONDS - start + 5)) -gt "$limit" ]; then
    echo "FAIL: $match of $total Ready CoreDNS replicas (Deployment wants $replicas) answer $name with '${want:-(no address)}'" >&2
    printf '%s' "$table" >&2
    exit 1
  fi
  sleep 5
done
EOF
chmod 0755 /usr/local/bin/kd-coredns

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: dns-lab
---
apiVersion: v1
kind: Namespace
metadata:
  name: dns-other
EOF
for ns in dns-lab dns-other; do
  kubectl -n "$ns" apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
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
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.39
        args: ["netexec", "--http-port=8080"]
        ports:
        - name: http
          containerPort: 8080
        readinessProbe:
          httpGet:
            path: /
            port: http
---
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: http
EOF
done
kubectl -n dns-lab apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: http
---
apiVersion: v1
kind: Service
metadata:
  name: api-alias
spec:
  type: ExternalName
  externalName: kubernetes.default.svc.cluster.local
---
apiVersion: v1
kind: Pod
metadata:
  name: client
spec:
  containers:
  - name: client
    image: registry.k8s.io/e2e-test-images/agnhost:2.39
EOF
kubectl -n dns-lab rollout status deployment/web --timeout=90s
kubectl -n dns-other rollout status deployment/web --timeout=90s
kubectl -n dns-lab wait --for=condition=Ready pod/client --timeout=90s

if [ -d /home/ubuntu ]; then
  chown -R ubuntu:ubuntu /home/ubuntu/ 2>/dev/null || true
fi
echo "Lab ready: namespaces dns-lab and dns-other, Services web, web-headless and api-alias, Pod client."

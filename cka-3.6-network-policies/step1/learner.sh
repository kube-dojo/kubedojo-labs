#!/bin/bash
# expect-exit: 0
# expect-output: ^frontend\s+1/1\s+Running\s+0\s+\S+\s+frontend$
# expect-output: ^backend\s+1/1\s+Running\s+0\s+\S+\s+backend$
# expect-output: ^database\s+1/1\s+Running\s+0\s+\S+\s+database$
kubectl -n netpol-lab get pods -L tier

# expect-exit: 0
# expect-output: \Adatabase\n\Z
kubectl -n netpol-lab get service database -o jsonpath='{.spec.selector.tier}{"\n"}'

# expect-exit: 0
# expect-output: ^backend=10\.244\.\d+\.\d+ database=10\.244\.\d+\.\d+$
BACKEND_IP=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}') &&
  DATABASE_IP=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}') &&
  [ -n "$BACKEND_IP" ] && [ -n "$DATABASE_IP" ] &&
  printf 'backend=%s database=%s\n' "$BACKEND_IP" "$DATABASE_IP"

# expect-exit: 0
# expect-output: ^kindnet\s+1\s+1\s+1\s+1\s+1\s
kubectl -n kube-system get daemonsets

# expect-exit: 0
# expect-output: ^No "skipping network policies" line in the kindnet log\.$
if kubectl -n kube-system get daemonset kindnet >/dev/null 2>&1; then
  if logs=$(kubectl -n kube-system logs daemonset/kindnet); then
    grep -i 'skipping network policies' <<<"$logs" ||
      echo 'No "skipping network policies" line in the kindnet log.'
  else
    echo 'Could not read the kindnet logs; fix that before you trust any policy result.' >&2
  fi
else
  echo 'This cluster does not run kindnet; step 2 proves whether its plugin enforces NetworkPolicy.'
fi

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: wget -q -O /dev/null -T 2 http://10\.244\.\d+\.\d+/$
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: wget
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: wget
kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: database: wget
kd-expect succeeds database wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: nslookup database\.netpol-lab\.svc\.cluster\.local$
kd-dns succeeds backend database.netpol-lab.svc.cluster.local

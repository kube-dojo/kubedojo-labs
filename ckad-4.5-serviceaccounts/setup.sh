#!/bin/bash
set -euo pipefail

kubectl --request-timeout=65s wait --for=condition=Ready node --all --timeout=60s
kubectl --request-timeout=10s create namespace sa-lab --dry-run=client -o yaml |
  kubectl --request-timeout=10s apply -f -
kubectl --request-timeout=25s -n sa-lab wait --for=create \
  serviceaccount/default configmap/kube-root-ca.crt --timeout=20s

# Read the JWT inside the Pod. Only the selected claim values cross kubectl exec.
cat > /usr/local/bin/kd-sa-claims <<'EOF'
#!/bin/bash
set -euo pipefail
uid=$(kubectl --request-timeout=10s -n sa-lab get pod sa-reader -o jsonpath='{.metadata.uid}')
[[ -n $uid ]] || { echo 'sa-reader has no Pod UID.' >&2; exit 1; }
# The quoted script expands variables inside the container.
# shellcheck disable=SC2016
kubectl --request-timeout=25s -n sa-lab exec sa-reader -- timeout 20 sh -ec '
  path=/var/run/secrets/kubernetes.io/serviceaccount/token
  [ -r "$path" ] || { echo "Projected token file is not readable." >&2; exit 1; }
  payload=$(cut -d. -f2 "$path" | tr "_-" "/+")
  [ -n "$payload" ] || { echo "Token has no JWT payload." >&2; exit 1; }
  while [ $(( ${#payload} % 4 )) -ne 0 ]; do payload="$payload="; done
  claims=$(printf "%s" "$payload" | base64 -d)
  printf "%s" "$claims" | grep -Fq "\"sub\":\"system:serviceaccount:sa-lab:dojo-reader\"" ||
    { echo "Token subject is not dojo-reader in sa-lab." >&2; exit 1; }
  printf "%s" "$claims" | grep -Fq "\"pod\":{\"name\":\"sa-reader\",\"uid\":\"$1\"}" ||
    { echo "Token Pod claim does not name this sa-reader UID." >&2; exit 1; }
  audience=$(printf "%s" "$claims" | sed -n "s/.*\"aud\":\[\([^]]*\)\].*/\1/p")
  exp=$(printf "%s" "$claims" | sed -n "s/.*\"exp\":\([0-9][0-9]*\).*/\1/p")
  warn=$(printf "%s" "$claims" | sed -n "s/.*\"warnafter\":\([0-9][0-9]*\).*/\1/p")
  now=$(date +%s)
  [ -n "$audience" ] && [ -n "$exp" ] && [ "$exp" -gt "$now" ] ||
    { echo "Token has no audience or has no future exp." >&2; exit 1; }
  echo "claims: $(printf "%s" "$claims" | grep -o "\"[a-z.]*\":" | tr -d "\":" | sort -u | tr "\n" " ")"
  echo "aud: $audience"
  echo "Pod binding: sa-reader UID matches"
  echo "exp in $(( (exp - now) / 86400 )) days ($(( (exp - now) / 60 )) minutes)"
  if [ -n "$warn" ]; then
    echo "warnafter in $(( (warn - now) / 60 )) minutes"
  else
    echo "warnafter claim absent"
  fi
' claims "$uid"
EOF

# A denial needs curl's HTTP-error exit and the API's 403 Status for this
# exact subject, verb, resource and namespace. Discard the successful list body.
cat > /usr/local/bin/kd-sa-http <<'EOF'
#!/bin/bash
want=${1:-}
case $want in
  forbidden|allowed) ;;
  *) echo 'Usage: kd-sa-http forbidden|allowed' >&2; exit 2 ;;
esac
# The quoted script reads the credential inside the container.
# shellcheck disable=SC2016
result=$(kubectl --request-timeout=25s -n sa-lab exec sa-reader -- sh -ec '
  dir=/var/run/secrets/kubernetes.io/serviceaccount
  token=$(cat "$dir/token")
  namespace=$(cat "$dir/namespace")
  if [ "$1" = allowed ]; then set -- -o /dev/null; else set --; fi
  curl -sS --fail-with-body --max-time 15 --cacert "$dir/ca.crt" "$@" \
    -H "Accept: application/json" \
    -H "Authorization: Bearer $token" -w "\nHTTP %{http_code}\n" \
    "https://kubernetes.default.svc/api/v1/namespaces/$namespace/pods"
' request "$want" 2>&1) && status=0 || status=$?

if [[ $want == allowed && $status == 0 ]] && grep -qx 'HTTP 200' <<<"$result"; then
  echo 'HTTP 200'
  exit 0
fi

subject='User \"system:serviceaccount:sa-lab:dojo-reader\" cannot list resource \"pods\" in API group \"\" in the namespace \"sa-lab\"'
if [[ $want == forbidden && $status == 22 && $result == *"$subject"* ]] &&
   grep -qx 'HTTP 403' <<<"$result" &&
   grep -qE '"reason":[[:space:]]*"Forbidden"' <<<"$result" &&
   grep -qE '"code":[[:space:]]*403([[:space:],}]|$)' <<<"$result"; then
  printf '%s\n' "$result"
  exit 0
fi

printf 'Expected %s. kubectl exec exited %s.\n' "$want" "$status" >&2
if [[ $status == 0 && $want == forbidden ]]; then
  echo 'The request succeeded before the lab granted Pod reads.' >&2
else
  printf '%s\n' "$result" >&2
fi
exit 1
EOF

# A denied authorization query has both exit 1 and the answer "no".
cat > /usr/local/bin/kd-sa-can-i <<'EOF'
#!/bin/bash
case ${1:-} in
  list-pods) verb=list; resource=pods; want=yes; attempts=10 ;;
  get-secrets) verb='get'; resource=secrets; want=no; attempts=1 ;;
  *) echo 'Usage: kd-sa-can-i list-pods|get-secrets' >&2; exit 2 ;;
esac
for (( attempt=1; attempt<=attempts; attempt++ )); do
  answer=$(timeout 6 kubectl --request-timeout=5s -n sa-lab auth can-i "$verb" "$resource" \
    --as=system:serviceaccount:sa-lab:dojo-reader 2>&1) && status=0 || status=$?
  if [[ $want == yes && $status == 0 && $answer == yes ||
        $want == no && $status == 1 && $answer == no ]]; then
    printf '%s\n' "$answer"
    exit 0
  fi
  # A new binding can take time to reach the authorizer. Retry a real "no" only.
  if [[ $status != 1 || $answer != no || $attempt == "$attempts" ]]; then
    printf 'Expected "%s" for %s %s. kubectl exited %s and reported: %s\n' \
      "$want" "$verb" "$resource" "$status" "$answer" >&2
    exit 1
  fi
  sleep 1
done
EOF

chmod 0755 /usr/local/bin/kd-sa-claims /usr/local/bin/kd-sa-http /usr/local/bin/kd-sa-can-i
echo 'Lab ready. Use the sa-lab namespace.'

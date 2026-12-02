#!/bin/bash
set -euo pipefail

kubectl --request-timeout=100s wait --for=condition=Ready node --all --timeout=90s
kubectl --request-timeout=10s apply -f - <<'YAML'
apiVersion: v1
kind: Namespace
metadata:
  name: crd-lab
YAML

# The terminal and Verify both use this command. Its probes query the live API.
cat > /usr/local/bin/cdlab <<'BASH'
#!/bin/bash
set -euo pipefail

kc() {
  timeout 100s kubectl --namespace=crd-lab "$@"
}

refuse() {
  local expected=$1 output status
  shift
  if output=$(kc "$@" 2>&1); then
    printf 'FAIL: expected refusal containing %s, but kubectl succeeded: %s\n' "$expected" "$output" >&2
    return 1
  else
    status=$?
  fi
  if [[ $status != 1 || $output != *"$expected"* ]]; then
    printf 'FAIL: expected refusal containing %s, got kubectl exit %s: %s\n' "$expected" "$status" "$output" >&2
    return 1
  fi
  printf 'Failed as expected: %s\n' "$output"
}

discovery() {
  local group=$1 expected=$2 output attempt
  for ((attempt=1; attempt<=10; attempt++)); do
    if ! output=$(kc --request-timeout=5s api-resources --api-group="$group" -o name); then
      printf 'FAIL: discovery request for %s failed.\n' "$group" >&2
      return 1
    fi
    if [[ ( -z $expected && -z $output ) ]] ||
      { [[ -n $expected ]] && grep -Fxq -- "$expected" <<<"$output"; }; then
      return 0
    fi
    sleep 1
  done
  printf 'FAIL: expected discovery for %s to show [%s], got [%s].\n' "$group" "$expected" "$output" >&2
  return 1
}

explain_website() {
  local output status attempt
  for ((attempt=1; attempt<=10; attempt++)); do
    if output=$(kc --request-timeout=5s explain websites.spec 2>&1); then
      printf '%s\n' "$output"
      return 0
    else
      status=$?
    fi
    if [[ $status != 1 || ( $output != *'couldn'\''t find resource for "example.com/v1, Resource=websites"'* &&
       $output != *'GVR (example.com/v1, Resource=websites) not found in OpenAPI schema'* ) ]]; then
      break
    fi
    sleep 1
  done
  printf 'FAIL: kubectl explain websites.spec exited %s: %s\n' "$status" "$output" >&2
  return 1
}

cache_refusal() {
  local name=$1 spec expected
  shift
  case $name in
    bad-type) spec='{"memoryLimit":"256"}'; expected='spec.memoryLimit in body must be of type integer' ;;
    too-small) spec='{"memoryLimit":64}'; expected='spec.memoryLimit in body should be greater than or equal to 128' ;;
    bad-policy) spec='{"memoryLimit":256,"policy":"fifo"}'; expected='spec.policy: Unsupported value: "fifo"' ;;
    no-limit) spec='{"policy":"lru"}'; expected='spec.memoryLimit: Required value' ;;
    typo) spec='{"memoryLimit":256,"polcy":"lru"}'; expected='unknown field "spec.polcy"' ;;
    *) printf 'FAIL: unknown cache validation case %s.\n' "$name" >&2; return 2 ;;
  esac
  refuse "$expected" --request-timeout=8s apply --validate=strict "$@" -f - <<JSON
{"apiVersion":"drill.example.com/v1","kind":"Cache","metadata":{"name":"$name"},"spec":$spec}
JSON
}

case ${1:-} in
  refuse) shift; refuse "$@" ;;
  discovery) shift; discovery "$@" ;;
  explain-website) explain_website ;;
  cache-refuse) shift; cache_refusal "$@" ;;
  *) kc "$@" ;;
esac
BASH
chmod 0755 /usr/local/bin/cdlab
echo 'Lab ready: crd-lab namespace and cdlab command.'

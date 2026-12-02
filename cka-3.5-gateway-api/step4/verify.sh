#!/bin/bash
# Step 4: route canary is accepted and splits canary.example.com between api-v1
# and api-v2 in the ratio 80:20, and 100 live requests through the Gateway all
# succeed and reach both backends and nothing else. Exit 0 when met, 1 when not.
# A failed kubectl or curl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
status=$(kubectl get httproute canary -n team-a -o jsonpath='{.status.parents[0].parentRef.namespace}/{.status.parents[0].parentRef.name} {.status.parents[0].conditions[?(@.type=="Accepted")].status}' 2>/dev/null) ||
  fail "HTTPRoute canary not found in team-a"
[ "$status" = "infra/web-gw True" ] || fail "route canary is not accepted by infra/web-gw (parent, Accepted: '$status')"
refs=$(kubectl get httproute canary -n team-a -o jsonpath='{.spec.hostnames[*]}|{range .spec.rules[*]}{range .backendRefs[*]}{.name}={.weight} {end};{end}' 2>/dev/null) ||
  fail "cannot read route canary"
[ "${refs%%|*}" = canary.example.com ] || fail "route canary must name exactly the hostname canary.example.com (got '${refs%%|*}')"
rules=${refs#*|}
[ "$(tr -cd ';' <<<"$rules")" = ";" ] || fail "route canary must have exactly one rule (got '$rules')"
pairs=$(tr ' ' '\n' <<<"${rules%;}" | grep . | sort)
[ "$(cut -d= -f1 <<<"$pairs" | tr '\n' ' ')" = "api-v1 api-v2 " ] ||
  fail "route canary must send to exactly api-v1 and api-v2 (got '$(echo $pairs)')"
v1=$(sed -n 's/^api-v1=//p' <<<"$pairs")
v2=$(sed -n 's/^api-v2=//p' <<<"$pairs")
[[ $v1 =~ ^[0-9]+$ && $v2 =~ ^[0-9]+$ ]] || fail "both backendRefs need an explicit weight (api-v1=$v1, api-v2=$v2)"
[ "$v2" -gt 0 ] && [ "$v1" -eq $((4 * v2)) ] ||
  fail "weights api-v1=$v1 api-v2=$v2 are not in the ratio 80:20"
addr=$(kubectl get gateway web-gw -n infra -o jsonpath='{.status.addresses[0].value}' 2>/dev/null) && [ -n "$addr" ] ||
  fail "Gateway infra/web-gw has no address"
split=$(kubectl exec client -n team-a -- sh -c 'for i in $(seq 1 100); do curl -fsS --max-time 5 -H "Host: canary.example.com" "http://$0/" || exit 1; echo; done' "$addr" 2>&1) ||
  fail "a request to canary.example.com failed: $(tail -n 1 <<<"$split")"
counts=$(sort <<<"$split" | uniq -c | awk '{print $2 "=" $1}' | tr '\n' ' ')
[ "$(grep -c . <<<"$split")" = 100 ] || fail "expected 100 answers, got: $counts"
grep -qvxE 'api-v1|api-v2' <<<"$split" && fail "a request reached something other than api-v1 or api-v2: $counts"
grep -qx api-v1 <<<"$split" && grep -qx api-v2 <<<"$split" ||
  fail "100 requests did not reach both backends: $counts"
echo "PASS: canary splits $v1:$v2 between api-v1 and api-v2; 100 requests gave $counts"
exit 0

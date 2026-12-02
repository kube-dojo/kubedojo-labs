#!/bin/bash
# Step 5: a ReferenceGrant in team-b lets HTTPRoutes from team-a reference the
# Service catalog, route catalog resolves its backend, and a live request
# through the Gateway reaches catalog. Exit 0 when met, 1 when not. A failed
# kubectl or curl call is unmet, never a value.
fail() { echo "FAIL: $*"; exit 1; }
grants=$(kubectl get referencegrants -n team-b -o jsonpath='{range .items[*]}{range .spec.from[*]}{.group}/{.kind}/{.namespace} {end}|{range .spec.to[*]}{.group}/{.kind}/{.name} {end}{"\n"}{end}' 2>/dev/null) ||
  fail "cannot list ReferenceGrants in team-b"
grep -qE '(^| )gateway\.networking\.k8s\.io/HTTPRoute/team-a .*\|(.* )?/Service/(catalog)? ' <<<"$grants" ||
  fail "no ReferenceGrant in team-b lets HTTPRoutes from team-a reference Service catalog (the grant belongs in the Service's namespace)"
status=$(kubectl get httproute catalog -n team-a -o jsonpath='{.status.parents[0].parentRef.namespace}/{.status.parents[0].parentRef.name} {.status.parents[0].conditions[?(@.type=="Accepted")].status} {.status.parents[0].conditions[?(@.type=="ResolvedRefs")].status}' 2>/dev/null) ||
  fail "HTTPRoute catalog not found in team-a"
[ "$status" = "infra/web-gw True True" ] ||
  fail "route catalog is not accepted with resolved references by infra/web-gw (parent, Accepted, ResolvedRefs: '$status')"
backend=$(kubectl get httproute catalog -n team-a -o jsonpath='{.spec.rules[*].backendRefs[*].namespace}/{.spec.rules[*].backendRefs[*].name}' 2>/dev/null) ||
  fail "cannot read route catalog"
[ "$backend" = team-b/catalog ] || fail "route catalog must send to Service team-b/catalog (got '$backend')"
got=$(kd-curl catalog.example.com / 2>&1) || fail "request to catalog.example.com failed: $got"
[ "$got" = "catalog [200]" ] || fail "catalog.example.com returned '$got', expected 'catalog [200]'"
echo "PASS: team-b grants team-a's routes access to catalog, and catalog.example.com reaches it."
exit 0

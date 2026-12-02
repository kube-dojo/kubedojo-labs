#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

rules=$(kubectl --request-timeout=10s -n sa-lab get role pod-reader -o go-template='
{{- len .rules -}}
{{- range .rules}}
  {{- range .apiGroups}}{{printf "\ngroup=%s" .}}{{end}}
  {{- range .resources}}{{printf "\nresource=%s" .}}{{end}}
  {{- range .resourceNames}}{{printf "\nname=%s" .}}{{end}}
  {{- range .nonResourceURLs}}{{printf "\nurl=%s" .}}{{end}}
  {{- range .verbs}}{{printf "\nverb=%s" .}}{{end}}
{{- end}}') || fail 'Read the pod-reader Role in sa-lab.'
rules=$(LC_ALL=C sort <<<"$rules") || fail 'Could not sort the pod-reader rules.'
[[ $rules == $'1\ngroup=\nresource=pods\nverb=get\nverb=list\nverb=watch' ]] ||
  fail "pod-reader must grant exactly get, list and watch on core Pods. Found: $rules"

reference=$(kubectl --request-timeout=10s -n sa-lab get rolebinding dojo-reader-pods \
  -o go-template='{{.roleRef.apiGroup}} {{.roleRef.kind}} {{.roleRef.name}}{{range .subjects}}{{printf "\n%s %s %s" .kind .namespace .name}}{{end}}') ||
  fail 'Read the dojo-reader-pods RoleBinding in sa-lab.'
[[ $reference == $'rbac.authorization.k8s.io Role pod-reader\nServiceAccount sa-lab dojo-reader' ]] ||
  fail "Bind pod-reader only to the sa-lab dojo-reader ServiceAccount. Found: $reference"

kd-sa-can-i list-pods || fail 'The Pod-list grant is not visible to the authorizer.'
kd-sa-http allowed || fail 'The in-Pod API request did not return HTTP 200.'
echo 'PASS: dojo-reader has the exact Pod read grant and its in-Pod call succeeds.'

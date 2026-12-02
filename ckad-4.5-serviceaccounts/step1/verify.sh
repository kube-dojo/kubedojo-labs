#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

kubectl --request-timeout=10s -n sa-lab get serviceaccount dojo-reader -o name ||
  fail 'Create the dojo-reader ServiceAccount in sa-lab.'

# Use the stored Pod fields and ensure the read-only mount points at that same volume.
details=$(kubectl --request-timeout=10s -n sa-lab get pod sa-reader -o go-template='
{{- .spec.serviceAccountName -}}
{{range .spec.volumes}}{{"\n"}}{{.name}}{{with .projected}}{{range .sources}}
  {{- with .serviceAccountToken}}{{printf " %s=%v" .path .expirationSeconds}}{{end}}
  {{- with .configMap}}{{printf " configMap=%s" .name}}{{range .items}}{{printf " %s=%s" .path .key}}{{end}}{{end}}
  {{- with .downwardAPI}}{{range .items}}{{printf " %s=%s" .path .fieldRef.fieldPath}}{{end}}{{end}}
{{- end}}{{end}}{{end}}
{{- range .spec.containers}}{{if eq .name "app"}}{{range .volumeMounts}}
  {{- printf "\n%s %s %v" .name .mountPath .readOnly}}
{{- end}}{{end}}{{end}}') || fail 'Read the stored sa-reader Pod before checking its admission projection.'

mapfile -t lines <<<"$details"
[[ ${lines[0]} == dojo-reader ]] || fail 'sa-reader must name the dojo-reader ServiceAccount.'
volume=${lines[1]%% *}
[[ $volume =~ ^kube-api-access-[a-z0-9]{5}$ &&
   ${lines[1]} == "$volume token=3607 configMap=kube-root-ca.crt ca.crt=ca.crt namespace=metadata.namespace" &&
   ${lines[2]} == "$volume /var/run/secrets/kubernetes.io/serviceaccount true" ]] ||
  fail "Expected kind's token, CA and namespace projection and its read-only mount. Found: $details"
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/sa-reader --timeout=80s ||
  fail 'sa-reader did not become Ready; inspect the Pod events.'
echo 'PASS: sa-reader uses dojo-reader and has the expected admission projection.'

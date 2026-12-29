#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
check_overlay() {
  local dir="$USER_HOME/kustomize/overlays/$1"
  test -s "$dir/kustomization.yaml"
  kubectl kustomize "$dir" | cmp - "$USER_HOME/$1-output.yaml"
  kubectl create --dry-run=client --validate=false -k "$dir" -o json | jq -se \
    --arg prefix "$1" --arg ns "$2" --arg image "$3" --argjson count "$4" --arg debug "$5" '
  [ .[] | if .kind == "List" then .items[] else . end ] |
  def resource($kind): map(select(.kind == $kind))[0];
  def web($name; $image; $count; $config):
    (resource("Deployment") |
      .metadata.name == $name and .spec.replicas == $count and
      .spec.selector.matchLabels == {"app":"web"} and
      .spec.template.metadata.labels.app == "web" and
      (.spec.template.spec.containers | length == 1) and
      (.spec.template.spec.containers[0] |
        .name == "nginx" and .image == $image and
        any(.ports[]?; .containerPort == 80) and
        any(.envFrom[]?; .configMapRef.name == $config))) and
    (resource("Service") |
      .metadata.name == $name and .spec.selector == {"app":"web"} and
      (.spec.ports | length == 1) and .spec.ports[0].port == 80 and
      (.spec.ports[0].targetPort // 80) == 80);
  (resource("ConfigMap") | .metadata.name) as $config |
  length == 3 and all(.[]; .metadata.namespace == $ns) and
  ($config != null) and ($config | test("^" + $prefix + "-app-config-[a-z0-9]{10}$")) and
  (resource("ConfigMap") | .data == {"ENV":$ns, "DEBUG":$debug}) and
  web($prefix + "-web-app"; $image; $count; $config)
' >/dev/null
}
check_overlay dev development nginx:1.27-alpine 1 true
check_overlay prod production nginx:1.27 3 false
echo "PASS"

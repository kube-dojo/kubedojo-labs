#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
dir="$USER_HOME/kustomize/base"
for file in deployment.yaml service.yaml kustomization.yaml; do
  test -s "$dir/$file"
done
kubectl kustomize "$dir" | cmp - "$USER_HOME/base-output.yaml"
kubectl create --dry-run=client --validate=false -k "$dir" -o json | jq -se '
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
  length == 2 and web("web-app"; "nginx:1.25"; 1; "app-config")
' >/dev/null
echo "PASS"

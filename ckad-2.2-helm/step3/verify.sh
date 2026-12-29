#!/bin/bash
set -euo pipefail
[[ $(helm version --template '{{.Version}}') == v4.3.3 ]]
history=$(helm history web -n helm-lab -o json)
jq -e '
  map(.revision) == [1, 2, 3] and
  all(.[]; .chart == "nginx-25.2.22") and
  .[-1].status == "deployed" and .[-1].rollback_revision == 1
' <<< "$history" >/dev/null
helm get values web -n helm-lab --revision 1 -o json | jq -e '
  .replicaCount == 2 and .service.type == "ClusterIP"
' >/dev/null
helm get values web -n helm-lab --revision 2 -o json | jq -e '
  .replicaCount == 3 and .service.type == "ClusterIP"
' >/dev/null
helm get values web -n helm-lab --revision 3 -o json | jq -e '
  .replicaCount == 2 and .service.type == "ClusterIP"
' >/dev/null
deployment=$(kubectl get deployment web-nginx -n helm-lab -o json)
jq -e '
  .metadata.annotations["meta.helm.sh/release-name"] == "web" and
  .metadata.annotations["meta.helm.sh/release-namespace"] == "helm-lab" and
  .spec.template.metadata.labels["app.kubernetes.io/instance"] == "web" and
  .spec.replicas == 2 and .metadata.generation == .status.observedGeneration and
  .status.updatedReplicas == 2 and .status.replicas == 2 and
  .status.readyReplicas == 2 and .status.availableReplicas == 2
' <<< "$deployment" >/dev/null
kubectl get service web-nginx -n helm-lab -o json | jq -e --argjson deployment "$deployment" '
  .metadata.annotations["meta.helm.sh/release-name"] == "web" and
  .metadata.annotations["meta.helm.sh/release-namespace"] == "helm-lab" and
  .spec.type == "ClusterIP" and .spec.selector == $deployment.spec.selector.matchLabels
' >/dev/null
echo "PASS"

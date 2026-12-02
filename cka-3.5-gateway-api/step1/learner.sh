#!/bin/bash
# expect-exit: 0
# expect-output: \A(?![\s\S]*gatewayclasses)
kubectl api-resources --api-group=gateway.networking.k8s.io

# expect-exit: 1
# expect-output: ^Error from server \(NotFound\): customresourcedefinitions\.apiextensions\.k8s\.io "gateways\.gateway\.networking\.k8s\.io" not found$
kubectl get crd gateways.gateway.networking.k8s.io

# expect-exit: 1
# expect-output: ^error: the server doesn't have a resource type "gatewayclass"$
kubectl get gatewayclass

# expect-exit: 0
curl -fsSL --max-time 60 -o ~/envoy-gateway-v1.10.0-install.yaml https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml

# expect-exit: 0
# expect-output: envoy-gateway-v1\.10\.0-install\.yaml: OK$
echo "f87f4d59b983aa760da52a2a0002c612028106fe69beefdf3d30cfb03905944e  $HOME/envoy-gateway-v1.10.0-install.yaml" | sha256sum --check --strict

# expect-exit: 0
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io/httproutes\.gateway\.networking\.k8s\.io serverside-applied$
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io/envoyproxies\.gateway\.envoyproxy\.io serverside-applied$
# expect-output: ^namespace/envoy-gateway-system serverside-applied$
# expect-output: ^validatingadmissionpolicy\.admissionregistration\.k8s\.io/safe-upgrades\.gateway\.networking\.k8s\.io serverside-applied$
# expect-output: ^deployment\.apps/envoy-gateway serverside-applied$
kubectl apply --server-side -f ~/envoy-gateway-v1.10.0-install.yaml

# expect-exit: 0
# expect-output: ^deployment\.apps/envoy-gateway condition met$
kubectl -n envoy-gateway-system wait deployment/envoy-gateway --for=condition=Available --timeout=110s

# expect-exit: 0
# expect-output: ^gatewayclasses\s+gc\s+gateway\.networking\.k8s\.io/v1\s+false\s+GatewayClass$
# expect-output: ^httproutes\s+gateway\.networking\.k8s\.io/v1\s+true\s+HTTPRoute$
# expect-output: ^referencegrants\s+refgrant\s+gateway\.networking\.k8s\.io/v1\s+true\s+ReferenceGrant$
# expect-output: ^listenersets\s+lset\s+gateway\.networking\.k8s\.io/v1\s+true\s+ListenerSet$
# expect-output: \A(?:[^\n]*\n){10}[^\n]*\n?\Z
kubectl api-resources --api-group=gateway.networking.k8s.io

# expect-exit: 0
# expect-output: ^gateways\.gateway\.networking\.k8s\.io\s+v1\.6\.1\s+experimental$
# expect-output: ^httproutes\.gateway\.networking\.k8s\.io\s+v1\.6\.1\s+experimental$
# expect-output: ^referencegrants\.gateway\.networking\.k8s\.io\s+v1\.6\.1\s+experimental$
kubectl get crd gateways.gateway.networking.k8s.io httproutes.gateway.networking.k8s.io referencegrants.gateway.networking.k8s.io \
  -o 'custom-columns=CRD:.metadata.name,RELEASE:.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version,CHANNEL:.metadata.annotations.gateway\.networking\.k8s\.io/channel'

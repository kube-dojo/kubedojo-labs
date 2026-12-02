#!/bin/bash
# expect-exit: 0
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io "caches\.drill\.example\.com" deleted$
cdlab delete crd caches.drill.example.com --timeout=90s

# expect-exit: 0
cdlab discovery drill.example.com ''

# expect-exit: 0
cdlab apply -f - <<'YAML'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: backuppolicies.drill.example.com
spec:
  group: drill.example.com
  scope: Cluster
  names:
    plural: backuppolicies
    singular: backuppolicy
    kind: BackupPolicy
    shortNames: [bp]
    categories: [drill]
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              schedule:
                type: string
              retentionDays:
                type: integer
                minimum: 1
YAML

# expect-exit: 0
cdlab wait --for=condition=Established crd/backuppolicies.drill.example.com --timeout=60s

# expect-exit: 0
cdlab discovery drill.example.com backuppolicies.drill.example.com

# expect-exit: 0
# expect-output: ^backuppolicies\s+bp\s+drill\.example\.com/v1\s+false\s+BackupPolicy\s*$
cdlab api-resources --api-group=drill.example.com --namespaced=false

# expect-exit: 0
cdlab apply -f - <<'YAML'
apiVersion: drill.example.com/v1
kind: BackupPolicy
metadata:
  name: nightly
spec:
  schedule: "0 2 * * *"
  retentionDays: 7
YAML

# expect-exit: 0
# expect-output: ^(?:backuppolicy\.drill\.example\.com/)?nightly(?:\s|$)
cdlab get drill

# expect-exit: 0
# expect-output: ^namespace=\[\] schedule=0 2 \* \* \*$
cdlab get bp nightly -o jsonpath='namespace=[{.metadata.namespace}] schedule={.spec.schedule}{"\n"}'

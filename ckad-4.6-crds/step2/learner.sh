#!/bin/bash
# expect-exit: 0
cdlab apply -f - <<'YAML'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: websites.example.com
spec:
  group: example.com
  scope: Namespaced
  names:
    plural: websites
    singular: website
    kind: Website
    shortNames: [ws]
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        required: [spec]
        properties:
          spec:
            type: object
            required: [domain]
            properties:
              domain:
                type: string
              replicas:
                type: integer
                minimum: 1
                maximum: 10
                default: 1
    additionalPrinterColumns:
    - name: Domain
      type: string
      jsonPath: .spec.domain
    - name: Replicas
      type: integer
      jsonPath: .spec.replicas
    - name: Age
      type: date
      jsonPath: .metadata.creationTimestamp
YAML

# expect-exit: 0
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io/websites\.example\.com condition met$
cdlab wait --for=condition=Established crd/websites.example.com --timeout=60s

# expect-exit: 0
cdlab discovery example.com websites.example.com

# expect-exit: 0
# expect-output: ^websites\.example\.com\s+Namespaced\s+v1\(storage\)\s+
cdlab get crd websites.example.com

# expect-exit: 0
# expect-output: ^websites\s+ws\s+example\.com/v1\s+true\s+Website\s*$
cdlab api-resources --api-group=example.com

# expect-exit: 0
# expect-output: ^GROUP:\s+example\.com$
# expect-output: ^KIND:\s+Website$
# expect-output: ^VERSION:\s+v1$
# expect-output: ^\s+domain\s+<string>\s+-required-
# expect-output: ^\s+replicas\s+<integer>
cdlab explain-website

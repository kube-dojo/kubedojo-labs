# Install and discover the Website API

Install a namespaced `Website` type with the short name `ws`. Require a domain, allow one to ten replicas with a default of one, and publish Domain, Replicas, and Age columns. Predict what `Established` and discovery each prove.

```bash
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
```

```bash
cdlab wait --for=condition=Established crd/websites.example.com --timeout=60s
```

```bash
cdlab discovery example.com websites.example.com
```

```bash
cdlab get crd websites.example.com
```

```bash
cdlab api-resources --api-group=example.com
```

```bash
cdlab explain-website
```

`Established` says the API server accepted the definition. The separate, uncached discovery check waits for the endpoint to appear. If discovery times out, inspect `NamesAccepted` and `Established` with `cdlab describe crd websites.example.com`. The published schema can lag discovery, so `cdlab explain-website` runs `kubectl explain websites.spec` and waits briefly only when the schema is missing.

Kubernetes 1.37 prints scope and storage version in the default CRD table. An older hosted server may show fewer columns. Read `cdlab get crd websites.example.com -o yaml` for the same fields.

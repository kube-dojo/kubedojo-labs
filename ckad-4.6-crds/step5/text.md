# Compare a cluster-scoped type

Delete the Cache CRD and wait until discovery lists nothing in `drill.example.com`. The delete removes the Cache instance along with its type.

Install `BackupPolicy` in that same group. Give it the short name `bp` and the category `drill`. Predict where Kubernetes will store `nightly` when `cdlab` passes `--namespace=crd-lab`.

```bash
cdlab delete crd caches.drill.example.com --timeout=90s
```

```bash
cdlab discovery drill.example.com ''
```

```bash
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
```

```bash
cdlab wait --for=condition=Established crd/backuppolicies.drill.example.com --timeout=60s
```

```bash
cdlab discovery drill.example.com backuppolicies.drill.example.com
```

```bash
cdlab api-resources --api-group=drill.example.com --namespaced=false
```

```bash
cdlab apply -f - <<'YAML'
apiVersion: drill.example.com/v1
kind: BackupPolicy
metadata:
  name: nightly
spec:
  schedule: "0 2 * * *"
  retentionDays: 7
YAML
```

```bash
cdlab get drill
```

```bash
cdlab get bp nightly -o jsonpath='namespace=[{.metadata.namespace}] schedule={.spec.schedule}{"\n"}'
```

`namespace=[]` means the object has no namespace. It belongs to the whole cluster and appears in the `drill` category. Give an example of a resource that should be cluster-scoped and one that should be namespaced. Leave the BackupPolicy CRD in place for Verify. You will delete it at the start of the next step.

The kind 1.37 client warns that the CRD delete is cluster-scoped when you pass a namespace. Hosted versions may print a different warning. The API's discovery and object metadata are the scope checks.

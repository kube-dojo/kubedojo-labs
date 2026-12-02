# Find five schema errors

Install the namespaced `Cache` type. Its schema requires integer `spec.memoryLimit` of at least `128` and allows `lru` or `lfu` as `spec.policy`.

```bash
cdlab apply -f - <<'YAML'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: caches.drill.example.com
spec:
  group: drill.example.com
  scope: Namespaced
  names:
    plural: caches
    singular: cache
    kind: Cache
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
            required: [memoryLimit]
            properties:
              memoryLimit:
                type: integer
                minimum: 128
              policy:
                type: string
                enum: [lru, lfu]
YAML
```

```bash
cdlab wait --for=condition=Established crd/caches.drill.example.com --timeout=60s
```

```bash
cdlab discovery drill.example.com caches.drill.example.com
```

Predict the field path and rule that rejects each object. Each `cache-refuse` command sends a Cache with that name and exactly the listed `spec` to `kubectl apply --validate=strict`.

| Object | Spec sent | Expected reason |
| --- | --- | --- |
| `bad-type` | `memoryLimit: "256"` | `spec.memoryLimit` must be an integer |
| `too-small` | `memoryLimit: 64` | `spec.memoryLimit` must be at least `128` |
| `bad-policy` | `memoryLimit: 256, policy: fifo` | `spec.policy` must be `lru` or `lfu` |
| `no-limit` | `policy: lru` | `spec.memoryLimit` is required |
| `typo` | `memoryLimit: 256, polcy: lru` | strict field validation rejects unknown `spec.polcy` |

```bash
cdlab cache-refuse bad-type
```

```bash
cdlab cache-refuse too-small
```

```bash
cdlab cache-refuse bad-policy
```

```bash
cdlab cache-refuse no-limit
```

```bash
cdlab cache-refuse typo
```

```bash
caches=$(cdlab get caches -o name) &&
  { [[ -z $caches ]] || { printf 'FAIL: unexpected stored Caches: %s\n' "$caches" >&2; false; }; } &&
  echo 'No Cache was stored.'
```

```bash
cdlab apply -f - <<'YAML'
apiVersion: drill.example.com/v1
kind: Cache
metadata:
  name: good-cache
spec:
  memoryLimit: 256
  policy: lru
YAML
```

```bash
cdlab wait cache/good-cache --for=jsonpath='{.spec.memoryLimit}'=256 --timeout=30s
```

Use the field path and the rule in each diagnostic to explain what happened. The Cache stays until the next step so Verify can read it and send the five invalid cases again as server-side dry runs.

The assertions expect the kind 1.37 diagnostics. Different Kubernetes versions can phrase a schema error differently, and stricter hosted admission can stop you before schema validation. Read the actual error if a probe fails.

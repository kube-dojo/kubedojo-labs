#!/bin/bash
# expect-exit: 0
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

# expect-exit: 0
cdlab wait --for=condition=Established crd/caches.drill.example.com --timeout=60s

# expect-exit: 0
cdlab discovery drill.example.com caches.drill.example.com

# expect-exit: 0
# expect-output: ^Failed as expected: .*spec\.memoryLimit in body must be of type integer
cdlab cache-refuse bad-type

# expect-exit: 0
# expect-output: ^Failed as expected: .*spec\.memoryLimit in body should be greater than or equal to 128
cdlab cache-refuse too-small

# expect-exit: 0
# expect-output: ^Failed as expected: .*spec\.policy: Unsupported value: "fifo"
cdlab cache-refuse bad-policy

# expect-exit: 0
# expect-output: ^Failed as expected: .*spec\.memoryLimit: Required value
cdlab cache-refuse no-limit

# expect-exit: 0
# expect-output: ^Failed as expected: .*unknown field "spec\.polcy"
cdlab cache-refuse typo

# expect-exit: 0
# expect-output: ^No Cache was stored\.$
caches=$(cdlab get caches -o name) &&
  { [[ -z $caches ]] || { printf 'FAIL: unexpected stored Caches: %s\n' "$caches" >&2; false; }; } &&
  echo 'No Cache was stored.'

# expect-exit: 0
cdlab apply -f - <<'YAML'
apiVersion: drill.example.com/v1
kind: Cache
metadata:
  name: good-cache
spec:
  memoryLimit: 256
  policy: lru
YAML

# expect-exit: 0
cdlab wait cache/good-cache --for=jsonpath='{.spec.memoryLimit}'=256 --timeout=30s

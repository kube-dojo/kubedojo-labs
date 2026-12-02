# Observe a missing resource type

List the CRDs, then try to apply a `Website` before its definition exists. Predict which part of the command path refuses it. The module's fresh kind cluster lists no CRDs. Killercoda can have unrelated CRDs, and this step requires only that the `Website` type be absent.

```bash
cdlab get crd
```

```bash
cdlab refuse 'no matches for kind "Website" in version "example.com/v1"' apply -f - <<'YAML'
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-blog
spec:
  domain: blog.example.com
YAML
```

`kubectl` discovery cannot map the kind to an API endpoint, so it refuses the request before it reaches storage. A timeout, permissions error, or connection error fails the refusal probe.

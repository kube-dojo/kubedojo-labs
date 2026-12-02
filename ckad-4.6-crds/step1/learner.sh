#!/bin/bash
# expect-exit: 0
# expect-output: ^No resources found\.?$
cdlab get crd

# expect-exit: 0
# expect-output: ^Failed as expected: .*no matches for kind "Website" in version "example.com/v1"
# expect-output: ^ensure CRDs are installed first
cdlab refuse 'no matches for kind "Website" in version "example.com/v1"' apply --dry-run=server -f - <<'YAML'
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-blog
spec:
  domain: blog.example.com
YAML

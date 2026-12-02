#!/bin/bash
# expect-exit: 0
cdlab apply -f - <<'YAML'
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-blog
spec:
  domain: blog.example.com
  replicas: 3
---
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-shop
spec:
  domain: shop.example.com
YAML

# expect-exit: 0
# expect-output: ^NAME\s+DOMAIN\s+REPLICAS\s+AGE\s*$
# expect-output: ^my-blog\s+blog\.example\.com\s+3\s+\S+\s*$
# expect-output: ^my-shop\s+shop\.example\.com\s+1\s+\S+\s*$
cdlab get websites

# expect-exit: 0
# expect-output: ^NAME\s+DOMAIN\s+REPLICAS\s+AGE\s*$
# expect-output: ^my-blog\s+blog\.example\.com\s+3\s+\S+\s*$
# expect-output: ^my-shop\s+shop\.example\.com\s+1\s+\S+\s*$
cdlab get website

# expect-exit: 0
# expect-output: ^NAME\s+DOMAIN\s+REPLICAS\s+AGE\s*$
# expect-output: ^my-blog\s+blog\.example\.com\s+3\s+\S+\s*$
# expect-output: ^my-shop\s+shop\.example\.com\s+1\s+\S+\s*$
cdlab get ws

# expect-exit: 0
cdlab wait website/my-shop --for=jsonpath='{.spec.replicas}'=1 --timeout=30s

# expect-exit: 0
cdlab patch website my-blog --type=merge -p '{"spec":{"replicas":2}}'

# expect-exit: 0
cdlab wait website/my-blog --for=jsonpath='{.spec.replicas}'=2 --timeout=30s

# expect-exit: 0
cdlab wait website/my-blog --for=jsonpath='{.spec.domain}'=blog.example.com --timeout=10s

# expect-exit: 0
# expect-output: ^Failed as expected: .*application/strategic-merge-patch\+json is not supported by example\.com/v1, Kind=Website
# expect-output: accepted media types include: application/json-patch\+json, application/merge-patch\+json, application/apply-patch\+yaml
cdlab refuse 'application/strategic-merge-patch+json is not supported by example.com/v1, Kind=Website' \
  patch website my-blog -p '{"spec":{"replicas":4}}'

# expect-exit: 0
cdlab wait website/my-blog --for=jsonpath='{.spec.replicas}'=2 --timeout=10s

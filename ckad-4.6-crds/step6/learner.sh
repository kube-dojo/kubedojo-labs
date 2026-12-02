#!/bin/bash
# expect-exit: 0
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io "backuppolicies\.drill\.example\.com" deleted$
cdlab delete crd backuppolicies.drill.example.com --timeout=90s

# expect-exit: 0
cdlab discovery drill.example.com ''

# expect-exit: 0
# expect-output: ^website\.example\.com/my-blog$
# expect-output: ^website\.example\.com/my-shop$
sites=$(cdlab get websites -o name) &&
  grep -Fxq 'website.example.com/my-blog' <<<"$sites" &&
  grep -Fxq 'website.example.com/my-shop' <<<"$sites" &&
  printf '%s\n' "$sites"

# expect-exit: 0
# expect-output: ^customresourcedefinition\.apiextensions\.k8s\.io "websites\.example\.com" deleted$
cdlab delete crd websites.example.com --timeout=90s

# expect-exit: 0
cdlab discovery example.com ''

# expect-exit: 0
# expect-output: ^Failed as expected: Error from server \(NotFound\): the server could not find the requested resource
cdlab refuse '(NotFound): the server could not find the requested resource' \
  get --raw /apis/example.com/v1/namespaces/crd-lab/websites/my-blog

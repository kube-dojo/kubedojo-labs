#!/bin/bash
# expect-exit: 0
# expect-output: ^secret/app-secret created$
kd-sec create secret generic app-secret \
  --from-literal=api-key='lab-api-key-placeholder' \
  --from-literal=db-password='lab-db-password-placeholder'

# expect-exit: 0
# expect-output: ^app-secret +Opaque +2 +\S+$
kd-sec get secret app-secret

# expect-exit: 0
# expect-output: \Aapi-key\ndb-password\n\Z
# shellcheck disable=SC2016 # The Go template, not the shell, expands $k.
kd-sec get secret app-secret -o go-template='{{range $k, $v := .data}}{{$k}}{{"\n"}}{{end}}'

# expect-exit: 0
# expect-output: \AbGFiLWFwaS1rZXktcGxhY2Vob2xkZXI=\n\Z
kd-sec get secret app-secret -o jsonpath='{.data.api-key}{"\n"}'

# expect-exit: 0
# expect-output: \Alab-api-key-placeholder\n\Z
enc=$(kd-sec get secret app-secret -o jsonpath='{.data.api-key}') && printf '%s' "$enc" | base64 -d && echo

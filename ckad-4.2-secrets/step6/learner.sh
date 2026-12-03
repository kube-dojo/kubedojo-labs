#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/secret-broken created$
# expect-output: ^pod/secret-broken-vol created$
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-broken
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    env:
    - name: MISSING_VALUE
      valueFrom:
        secretKeyRef:
          name: app-secret
          key: missing-key
---
apiVersion: v1
kind: Pod
metadata:
  name: secret-broken-vol
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: cfg
      mountPath: /config
  volumes:
  - name: cfg
    secret:
      secretName: app-secret
      items:
      - key: missing-key
        path: value
EOF

# expect-exit: 0
# expect-output: ^pod/secret-broken condition met$
kd-sec wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError \
  pod/secret-broken --timeout=90s

# expect-exit: 0
# expect-output: \Acouldn't find key missing-key in Secret secret-lab/app-secret\n\Z
kd-sec get pod secret-broken -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'

# expect-exit: 0
# expect-output: ^Error: couldn't find key missing-key in Secret secret-lab/app-secret$
kd-sec-events secret-broken Failed

# expect-exit: 0
# expect-output: \APending\n\Z
kd-sec get pod secret-broken-vol -o jsonpath='{.status.phase}{"\n"}'

# expect-exit: 0
# expect-output: references non-existent secret key: missing-key$
kd-sec-events secret-broken-vol FailedMount

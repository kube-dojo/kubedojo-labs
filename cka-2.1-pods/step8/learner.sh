#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "broken" deleted
kd-pod delete pod broken --timeout=60s

# expect-exit: 0
# expect-output: \A\Z
kd-pod run quick --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --labels=app=web,env=test --port=80 --env=MODE=drill \
  --dry-run=client -o yaml > "$HOME/quick.yaml"

# expect-exit: 0
# expect-output: ^\d+:\s+- containerPort: 80$
# expect-output: ^\d+:\s+- name: MODE$
# expect-output: ^\d+:\s+restartPolicy: Always$
grep -nE 'restartPolicy|containerPort|MODE' "$HOME/quick.yaml"

# expect-exit: 0
# expect-output: ^pod/quick created$
kd-pod apply -f "$HOME/quick.yaml"

# expect-exit: 0
# expect-output: ^pod/quick condition met$
kd-pod wait pod/quick --for=condition=Ready --timeout=90s

# expect-exit: 0
# expect-output: ^quick\s+1/1\s+Running\s+0\s+\S+\s+app=web,env=test$
kd-pod get pod quick --show-labels

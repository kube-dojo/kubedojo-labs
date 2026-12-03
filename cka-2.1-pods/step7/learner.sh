#!/bin/bash
# expect-exit: 0
# expect-output: ^pod "failing" deleted
kd-pod delete pod failing --timeout=60s

# expect-exit: 0
# expect-output: ^pod/broken created$
kd-pod run broken --image=nginx:1.30.8-does-not-exist

# expect-exit: 0
# expect-output: ^pod/broken condition met$
kd-pod wait pod/broken --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=ImagePullBackOff --timeout=90s

# expect-exit: 0
# expect-output: ^broken\s+0/1\s+(ImagePullBackOff|ErrImagePull)\s+0\s
kd-pod get pod broken

# expect-exit: 0
# expect-output: ^pod/broken image updated$
kd-pod set image pod/broken broken=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9

# expect-exit: 0
# expect-output: ^pod/broken condition met$
kd-pod wait pod/broken --for=condition=Ready --timeout=90s

# expect-exit: 0
# expect-output: ^broken\s+1/1\s+Running\s+\d+
kd-pod get pod broken

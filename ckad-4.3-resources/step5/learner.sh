#!/bin/bash
# expect-exit: 0
# expect-output: ^limitrange/container-defaults created$
# expect-output: ^resourcequota/compute-quota created$
kd-res apply --namespace res-policy -f - <<'EOF'
apiVersion: v1
kind: LimitRange
metadata:
  name: container-defaults
spec:
  limits:
  - type: Container
    default:
      cpu: 200m
      memory: 64Mi
    defaultRequest:
      cpu: 100m
      memory: 32Mi
    max:
      memory: 128Mi
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
spec:
  hard:
    requests.memory: 48Mi
    pods: "5"
EOF

# expect-exit: 0
# expect-output: ^resourcequota/compute-quota condition met$
# expect-output: ^pod/defaulted created$
# expect-output: ^\{"limits":\{"cpu":"200m","memory":"64Mi"\},"requests":\{"cpu":"100m","memory":"32Mi"\}\}$
# expect-output: ^Burstable$
# expect-output: "kubernetes\.io/limit-ranger":"LimitRanger plugin set: [^"]*container defaulted
kd-res wait --namespace res-policy resourcequota/compute-quota --timeout=60s --for=jsonpath='{.status.hard.pods}'=5 &&
  kd-res run defaulted --namespace res-policy --restart=Never \
    --image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec -- sleep 3600 &&
  kd-res get pod defaulted --namespace res-policy \
    -o jsonpath='{.spec.containers[0].resources}{"\n"}{.status.qosClass}{"\n"}{.metadata.annotations}{"\n"}'

# expect-exit: 0
# expect-output: ^Failed as expected: Error from server \(Forbidden\): .*pods "too-large" is forbidden: maximum memory usage per Container is 128Mi, but limit is 256Mi
kd-must-fail 'maximum memory usage per Container is 128Mi, but limit is 256Mi' \
  kd-res apply --namespace res-policy -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: too-large
spec:
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      limits:
        memory: 256Mi
EOF

# expect-exit: 0
# expect-output: ^Failed as expected: .*exceeded quota: compute-quota, requested: requests\.memory=32Mi, used: requests\.memory=32Mi, limited: requests\.memory=48Mi
kd-must-fail 'exceeded quota: compute-quota' \
  kd-res run defaulted-2 --namespace res-policy --restart=Never \
  --image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec -- sleep 3600

# expect-exit: 0
# expect-output: ^pods +1 +5$
# expect-output: ^requests\.memory +32Mi +48Mi$
kd-res describe resourcequota compute-quota --namespace res-policy

# expect-exit: 0
# expect-output: \ANAME +READY +STATUS +RESTARTS +AGE\ndefaulted +[^\n]*\n\Z
kd-res get pods --namespace res-policy

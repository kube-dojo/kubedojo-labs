# Let a LimitRange and a ResourceQuota decide

In `res-policy`, create a LimitRange that sets container defaults and a `128Mi` memory maximum, and a ResourceQuota that allows `48Mi` of memory requests in total. Then create three Pods: one without resources, one whose memory limit exceeds the maximum, and a second Pod without resources. Predict which Pods the API server admits and the stored resources of the first.

```bash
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
kd-res wait --namespace res-policy resourcequota/compute-quota --timeout=60s --for=jsonpath='{.status.hard.pods}'=5 &&
  kd-res run defaulted --namespace res-policy --restart=Never \
    --image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec -- sleep 3600 &&
  kd-res get pod defaulted --namespace res-policy \
    -o jsonpath='{.spec.containers[0].resources}{"\n"}{.status.qosClass}{"\n"}{.metadata.annotations}{"\n"}'
```

Expect `limitrange/container-defaults created`, `resourcequota/compute-quota created`, and `resourcequota/compute-quota condition met` once the quota controller has recorded the quota's limits (until then, quota admission refuses Pods because the quota's status is unknown). Then `pod/defaulted created` and three lines: `{"limits":{"cpu":"200m","memory":"64Mi"},"requests":{"cpu":"100m","memory":"32Mi"}}`, `Burstable`, and an annotations map whose `kubernetes.io/limit-ranger` value starts with `LimitRanger plugin set:` and names the CPU and memory requests and limits it set for container `defaulted`.

Now try the two Pods the policy should refuse:

```bash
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
kd-must-fail 'exceeded quota: compute-quota' \
  kd-res run defaulted-2 --namespace res-policy --restart=Never \
  --image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec -- sleep 3600
kd-res describe resourcequota compute-quota --namespace res-policy
kd-res get pods --namespace res-policy
```

The module tests the `too-large` refusal with an inline `if` block, because its manifest arrives on standard input; `kd-must-fail` passes standard input through to the command, so the same message test fits on one line here. An `UNEXPECTED:` line means the API server admitted the Pod or refused it for another reason. Expect `too-large` to be refused with `Error from server (Forbidden)` and a message containing `pods "too-large" is forbidden: maximum memory usage per Container is 128Mi, but limit is 256Mi`. `defaulted-2` is refused with a message containing `exceeded quota: compute-quota, requested: requests.memory=32Mi, used: requests.memory=32Mi, limited: requests.memory=48Mi`: the LimitRange gave it the same `32Mi` request as `defaulted`, and two of them would need `64Mi`. The quota description shows `pods` used `1` of `5` and `requests.memory` used `32Mi` of `48Mi`, and `get pods` lists only `defaulted`. Neither refused Pod reached the scheduler.

The check reads both policy objects, the stored resources, QoS class and LimitRanger annotation of `defaulted`, and the quota's recorded usage, then repeats both refused creations as server-side dry runs and requires the same messages. The refusals come from the `LimitRanger` and `ResourceQuota` admission plugins, which the module's kind cluster enables; the hosted backend's plugin list and message wording were not verified.

Match each refusal to the admission plugin that produced it, and explain why the quota could count `defaulted` even though its command named no resources.

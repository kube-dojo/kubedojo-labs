# Diagnose two broken references

Create two Pods: `secret-broken` asks for a key that `app-secret` does not have through `secretKeyRef`, and `secret-broken-vol` lists the same missing key under volume `items`. Predict the waiting reason or phase of each before you read them.

```bash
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
kd-sec wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError \
  pod/secret-broken --timeout=90s
kd-sec get pod secret-broken -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'
kd-sec-events secret-broken Failed
kd-sec get pod secret-broken-vol -o jsonpath='{.status.phase}{"\n"}'
kd-sec-events secret-broken-vol FailedMount
```

Expect two `pod/<name> created` lines, then `pod/secret-broken condition met`. The waiting message reads `couldn't find key missing-key in Secret secret-lab/app-secret`, and the `Failed` event repeats it after `Error: `. `secret-broken-vol` stays in phase `Pending`, and its `FailedMount` event message ends in `references non-existent secret key: missing-key`.

The module reads the events with `kubectl get events --field-selector involvedObject.name=<pod>,reason=<reason>` and tells you to run it again after about 30 seconds if it prints nothing yet. `kd-sec-events` runs the same query and does that waiting for you, for at most 30 seconds. The kubelet retries with a growing delay, so a later `FailedMount` event can add a second message.

The check reads each Pod's stored reference, then requires the `CreateContainerConfigError` reason and the exact missing-key message on `secret-broken`, and the `Pending` phase with a `FailedMount` event that names the missing key on `secret-broken-vol`. A Pod that is merely slow does not count. The exact wording of these messages comes from the hosted kubelet's version, which this lab did not verify; the module's text is from Kubernetes 1.37.

Match each broken reference to its waiting reason or event.

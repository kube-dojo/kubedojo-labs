# Enforce Restricted and prove the sandbox

Label `sc-restricted` to enforce Restricted. Predict which controls admission will require from a Pod that sets only the non-root fields. Use a server dry run so the test cannot store the Pod.

```bash
kd-sc label namespace sc-restricted pod-security.kubernetes.io/enforce=restricted --overwrite
kd-sc get namespace sc-restricted -o jsonpath='{.metadata.labels}{"\n"}'
kd-sc-restricted <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: half-hardened
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML
kd-sc -n sc-restricted get pods
```

Expect a Forbidden error that names `allowPrivilegeEscalation != false`, `unrestricted capabilities` and `seccompProfile`. The guard requires the Restricted refusal and all three reasons. It retries only when the dry run successfully creates the candidate in memory before the namespace label takes effect. The namespace should have no Pods before you apply the compliant manifest.

Kind 1.37 enables Pod Security Admission. The hosted backend may have different defaults, exempt the namespace, or run a different plugin. If the labeled namespace still admits the half-hardened Pod or another plugin refuses it first, the expected Restricted result cannot be established.

Create the compliant Pod and observe its process state.

```bash
kd-sc -n sc-restricted apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: restricted-ok
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 3000
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ['ALL']
    volumeMounts:
    - name: tmp
      mountPath: /tmp
  volumes:
  - name: tmp
    emptyDir: {}
YAML
kd-sc -n sc-restricted wait --for=condition=Ready pod/restricted-ok --timeout=90s
kd-sc -n sc-restricted exec restricted-ok -- timeout 20 id
kd-sc -n sc-restricted exec restricted-ok -- timeout 20 grep -E '^(CapEff|NoNewPrivs|Seccomp):' /proc/1/status
```

Expect UID 1000 and primary GID 3000. `CapEff` is all zeroes, `NoNewPrivs: 1` shows that the process cannot gain privileges and `Seccomp: 2` shows that a filter is in use. Match each missing control in the refusal to the field that satisfies it.

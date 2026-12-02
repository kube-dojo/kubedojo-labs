# Assign a ServiceAccount and read the stored projection

Create `dojo-reader` in `sa-lab`. Create a Pod named `sa-reader` with that ServiceAccount. Predict the projected volume's name prefix and the token source's `expirationSeconds`.

```bash
kubectl --request-timeout=10s -n sa-lab create serviceaccount dojo-reader
kubectl --request-timeout=10s -n sa-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: sa-reader
spec:
  serviceAccountName: dojo-reader
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
YAML
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/sa-reader --timeout=80s
```

Read the stored Pod and the namespace's ServiceAccount table.

```bash
kubectl --request-timeout=10s -n sa-lab get pod sa-reader -o jsonpath='{.spec.serviceAccountName}{"\n"}{range .spec.volumes[*]}{.name}{" "}{.projected.sources[0].serviceAccountToken.expirationSeconds}{" "}{.projected.sources[1].configMap.name}{" "}{.projected.sources[2].downwardAPI.items[0].fieldRef.fieldPath}{"\n"}{end}{.spec.containers[0].volumeMounts[0].mountPath}{"\n"}'
kubectl --request-timeout=10s -n sa-lab get serviceaccounts
```

In kind 1.37, the Pod shows `dojo-reader`, then `kube-api-access-<five characters> 3607 kube-root-ca.crt metadata.namespace`, then `/var/run/secrets/kubernetes.io/serviceaccount`. ServiceAccount admission adds the volume and a read-only mount. A cluster with different admission settings may omit or alter that projection. The ServiceAccount table shows `default` and `dojo-reader` under `NAME` and `AGE` in 1.37. An older API server may also show `SECRETS`.

Explain where you found evidence of a token projection and why the ServiceAccount table alone cannot supply that evidence. If the Pod is slow to start, inspect `kubectl -n sa-lab describe pod sa-reader` and repeat the bounded wait once the scheduling or image-pull problem is resolved.

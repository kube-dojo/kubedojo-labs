# Run a Pod with no automatically mounted credential

Create a Pod called `dojo-no-api` in `sa-lab`. Set `automountServiceAccountToken: false` on the Pod and leave `serviceAccountName` unset. Use the same curl image as `sa-reader` and run `sleep 3600`. Predict what identity admission assigns and whether it adds a volume.

<details>
<summary>Hint</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: dojo-no-api
spec:
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: curlimages/curl:8.23.0@sha256:3fb7e13e5d179a845c97d78204f3f1064d1907037f26a3ebf91710571151fd93
    command: ['sleep', '3600']
```

</details>

After you create the Pod, inspect the stored spec and check for the credential inside the container.

```bash
kubectl --request-timeout=85s -n sa-lab wait --for=condition=Ready pod/dojo-no-api --timeout=80s &&
  kubectl --request-timeout=10s -n sa-lab get pod dojo-no-api -o jsonpath='sa={.spec.serviceAccountName} automount={.spec.automountServiceAccountToken} volumes={.spec.volumes}{"\n"}' &&
  kubectl --request-timeout=25s -n sa-lab exec dojo-no-api -- timeout 20 sh -ec '
  if [ -e /var/run/secrets/kubernetes.io/serviceaccount/token ] ||
     [ -L /var/run/secrets/kubernetes.io/serviceaccount/token ]; then
    echo "A ServiceAccount token file exists." >&2
    exit 1
  fi
  echo "no ServiceAccount token file"
'
```

In kind 1.37 the spec shows `sa=default automount=false volumes=` and the in-container check prints `no ServiceAccount token file`. The file check exits 1 if it finds an entry at the token path. Different admission settings can affect the default identity or add other volumes on Killercoda. Explain why the Pod still has an identity after you turn off automatic credential mounting.

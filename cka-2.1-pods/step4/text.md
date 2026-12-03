# Watch the API server refuse an immutable change

Try to add an environment variable to the running `web` container with a JSON patch, prove nothing changed, then make an allowed change: a label. Predict which component refuses the patch and whether the label succeeds.

```bash
kd-must-fail 'spec: Forbidden: pod updates may not change fields other than' \
  kd-pod patch pod webapp --type=json -p '[{"op":"add","path":"/spec/containers/0/env","value":[{"name":"MODE","value":"debug"}]}]'
if ! env=$(kd-pod get pod webapp -o jsonpath='{.spec.containers[0].env}'); then
  echo 'UNEXPECTED: reading the pod failed, so nothing is proven.' >&2
  false
elif [[ -n $env ]]; then
  echo "UNEXPECTED: env was stored: $env" >&2
  false
else
  echo 'The refused patch stored nothing.'
fi
kd-pod label pod webapp tier=frontend
kd-pod get pod webapp -L tier
```

Expect `Failed as expected:` followed by `The Pod "webapp" is invalid: spec: Forbidden: pod updates may not change fields other than` and the list of updatable fields (container and init-container images, `activeDeadlineSeconds`, additions to `tolerations`, and the `terminationGracePeriodSeconds` case), then a diff of the change it refused. `kd-must-fail` requires that text, so the refusal is the normal path; an `UNEXPECTED:` line means the patch was accepted or refused for another reason, for example by an admission plugin on the hosted backend that this lab did not verify. The next line reads `The refused patch stored nothing.` The label is metadata, so `pod/webapp labeled` follows, and `get pod -L tier` shows a TIER column with `frontend`. Drill B changes an image in place, the other kind of allowed update.

The check reads the `tier` label, repeats the environment patch as a server-side dry run that must be refused with the same reason, and reads the stored environment.

Explain why the label succeeded and the environment variable did not, and name the two ways to give a running workload a new environment variable.

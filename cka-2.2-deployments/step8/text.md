# Target a specific revision

Inspect revision 1 before restoring it. In this run it is the original template without `WORKLOAD_MODE`. If you have repeated earlier steps, inspect the history and choose the matching revision before running undo.

```bash
kd-deploy rollout history deployment/webapp --revision=1
kd-deploy rollout undo deployment/webapp --to-revision=1
kd-deploy rollout status deployment/webapp --timeout=90s
original=$(kd-deploy get deployment webapp -o \
  'jsonpath={.spec.template.spec.containers[0].image}{"|"}{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}') &&
  [[ $original == "nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9|" ]] &&
  echo 'Revision 1 restored: the original image without WORKLOAD_MODE.'
```

Expect the revision 1 template with `Image:` `nginx:1.30.8@sha256:...` and no environment, then `rolled back`, `successfully rolled out`, and `Revision 1 restored: the original image without WORKLOAD_MODE.`

The module's task ends with `dlab delete deployment webapp`. Here that delete opens the next step, so the check can read the restored state first: it reads the template and the rollout's counts, and requires the revision-1 ReplicaSet to run the five replicas, renumbered as revision 6 with `deployment.kubernetes.io/revision-history` `1`.

Explain why `rollout history` no longer lists revision 1.

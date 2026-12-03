# Batch two template changes

Pause, change the image and an environment variable, and check the ReplicaSet list after the controller observes the paused edits. Resume and verify that one ReplicaSet was added for both changes.

```bash
before_pause=$(kd-deploy get rs -l app=webapp -o name) &&
  before_count=$(awk 'END {print NR}' <<<"$before_pause") &&
  echo "$before_count ReplicaSets before the pause"
kd-deploy rollout pause deployment/webapp
kd-deploy set env deployment/webapp WORKLOAD_MODE=practice
kd-deploy set image deployment/webapp "nginx=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9"
generation=$(kd-deploy get deployment webapp -o jsonpath='{.metadata.generation}') &&
  [[ -n $generation ]] &&
  kd-deploy wait deployment/webapp --for="jsonpath={.status.observedGeneration}=$generation" --timeout=20s &&
  during_pause=$(kd-deploy get rs -l app=webapp -o name) &&
  [[ $during_pause == "$before_pause" ]] &&
  echo 'No new ReplicaSet while paused.'
kd-deploy rollout resume deployment/webapp
kd-deploy rollout status deployment/webapp --timeout=90s
after_resume=$(kd-deploy get rs -l app=webapp -o name) &&
  after_count=$(awk 'END {print NR}' <<<"$after_resume") &&
  final_template=$(kd-deploy get deployment webapp -o \
    'jsonpath={.spec.template.spec.containers[0].image}{"|"}{.spec.template.spec.containers[0].env[?(@.name=="WORKLOAD_MODE")].value}') &&
  [[ $after_count -eq $((before_count + 1)) && $final_template == "nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9|practice" ]] &&
  printf 'One rollout applied the image and environment changes.\n'
```

The module sets the image first and the variable second. This lab sets the variable first. While a Deployment is paused, the controller creates no ReplicaSet, but it still adopts an existing ReplicaSet whose template matches the edited one and gives it the next revision number. After the image change alone, the template is the original one, so revision 1 would become revision 5, and the next step's `undo --to-revision=1` would find no revision 1. With the variable set first, no intermediate template matches an existing ReplicaSet.

Expect `3 ReplicaSets before the pause`, then `paused`, `env updated` and `image updated`. The wait prints `condition met` once the controller has observed the edits, and the list is unchanged: `No new ReplicaSet while paused.` After `resumed` and `successfully rolled out`, expect one extra ReplicaSet and a completed rollout with both template changes: `One rollout applied the image and environment changes.`

The check reads the paused flag, the template and the rollout's counts, then requires revisions 1, 3 and 4 at zero replicas and one new revision 5 with both changes. Without the pause, each change starts its own rollout: the variable alone adds revision 5 with the second image, and the image change adds revision 6.

Explain what the pause changed about the number of rollouts.

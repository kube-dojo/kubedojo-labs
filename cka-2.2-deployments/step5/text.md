# Diagnose a progress deadline

Use an image reference with a nonexistent tag on `registry.invalid`. The reserved `.invalid` domain cannot resolve in public DNS, so this reference cannot pull an image from a public registry. Shorten the Deployment deadline to 25 seconds. The client wait deadline is longer, to give the controller time to report its own deadline.

```bash
kd-deploy patch deployment webapp --type=strategic --patch \
  '{"metadata":{"annotations":{"kubernetes.io/change-cause":"Intentionally unpullable image"}},"spec":{"progressDeadlineSeconds":25,"template":{"spec":{"containers":[{"name":"nginx","image":"registry.invalid/nginx:never-published"}]}}}}'
kd-must-fail 'deployment "webapp" exceeded its progress deadline' \
  kd-deploy rollout status deployment/webapp --timeout=90s
condition=$(kd-deploy get deployment webapp -o \
  'jsonpath={range .status.conditions[?(@.type=="Progressing")]}{.status}{"|"}{.reason}{end}') &&
  [[ $condition == 'False|ProgressDeadlineExceeded' ]] &&
  printf 'Progressing condition: %s\n' "$condition"
kd-deploy get rs -l app=webapp
kd-deploy get pods -l app=webapp
kd-deploy describe pods -l app=webapp
```

Expect `kubectl` to exit non-zero with the named progress-deadline message: `kd-must-fail` prints `Failed as expected:` and `error: deployment "webapp" exceeded its progress deadline`. The Deployment condition independently confirms that the controller reported the deadline: `Progressing condition: False|ProgressDeadlineExceeded`. Identify the new ReplicaSet (READY `0`) and use the failing Pod's waiting state (`ErrImagePull` or `ImagePullBackOff`) and events to trace the pull failure. If the client times out before the controller reports the deadline, `kd-must-fail` prints `UNEXPECTED:`. A registry mirror or DNS setup on the hosted backend, which this lab did not verify, changes the pull error text but not the waiting reason.

The check reads the `Progressing` condition, requires the new ReplicaSet's Pods to wait on `ErrImagePull` or `ImagePullBackOff`, and reads the stored deadline, image and change cause. It also requires at least four available replicas: the rollout may take down only one of the five old Pods while the new ones cannot start.

Explain why the old Pods kept serving while the new ReplicaSet could not start any Pod.

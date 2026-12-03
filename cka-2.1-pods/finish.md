# Review the evidence

You proved a Pod's start order from the timestamps the kubelet recorded, watched a readiness failure keep the Pod out of service without restarting anything, read a shared log file from a sidecar, watched the API server refuse a change to an immutable field, and timed a deletion that a `preStop` hook held open. The drills read an exit code from the container status, fixed an image in place, and applied a generated manifest.

The module's Drill C ends with `podlab delete -f "$PODLAB_DIR/quick.yaml"` and removes the manifest. The last step here leaves `quick` and `~/quick.yaml` in place so its check can read them; the platform discards the cluster.

## Learner check

Before you move on, explain why `kubectl set image` worked on a bare Pod when the environment patch did not, and name the two ways to give a running workload a new environment variable.

Continue to [CKA 2.2: Deployments](https://killercoda.com/kubedojo/scenario/cka-2.2-deployments).

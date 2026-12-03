# Review the evidence

You proved the Deployment, ReplicaSet and Pod chain from owner UIDs, scaled without a new ReplicaSet, rolled out a second image with a recorded change cause, read a progress deadline from the Deployment's `Progressing` condition, undid it, batched two template changes into one rollout, and restored a chosen revision. The drills switched a Deployment to `Recreate` and scaled another to zero and back.

The module's last drill ends with `dlab delete deployment scale-test`. The last step here leaves `scale-test` in place so its check can read it; the platform discards the cluster.

## Learner check

Before you move on, explain why you would schedule a downtime window for a `Recreate` rollout even when its final state looks healthy, and why `rollout history` lost revision 1 after you restored it.

Continue to [CKA 2.3: DaemonSets and StatefulSets](https://killercoda.com/kubedojo/scenario/cka-2.3-daemonsets-statefulsets).

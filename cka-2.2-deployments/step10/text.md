# Drill: scale to zero and back

First delete `recreate-demo`, the delete that closes the previous drill. Then practise scaling to zero and back. The Deployment remains while its ReplicaSet scales down, then uses the same template to restore capacity.

```bash
kd-deploy delete deployment recreate-demo --wait=true --timeout=60s
kd-deploy create deployment scale-test --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=2
kd-deploy rollout status deployment/scale-test --timeout=90s
kd-deploy scale deployment scale-test --replicas=0
kd-deploy rollout status deployment/scale-test --timeout=90s
desired=$(kd-deploy get rs -l app=scale-test -o jsonpath='{.items[*].spec.replicas}') &&
  [[ $desired == 0 ]] &&
  echo 'The ReplicaSet of scale-test is scaled to zero.'
kd-deploy scale deployment scale-test --replicas=2
kd-deploy rollout status deployment/scale-test --timeout=90s
available=$(kd-deploy get deployment scale-test -o jsonpath='{.status.availableReplicas}') &&
  [[ $available == 2 ]] &&
  echo 'scale-test has two available replicas again.'
```

Expect `deployment.apps "recreate-demo" deleted from deploy-lab namespace`, `deployment.apps/scale-test created` and a rollout, then one ReplicaSet at zero desired replicas, followed by two available replicas.

The module's drill ends with `dlab delete deployment scale-test`. The last step here leaves `scale-test` in place so the check can read it; the platform discards the cluster. The check requires the deployment controller's `ScalingReplicaSet` event that scaled the ReplicaSet from 2 to 0, then reads the replica and available counts and requires one ReplicaSet, still revision 1, with two replicas.

Explain why scaling to zero kept the Deployment and its ReplicaSet.

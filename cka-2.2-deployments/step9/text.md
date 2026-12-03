# Drill: switch to the Recreate strategy

First delete `webapp`, the delete that closes the module's Task 7. Then generate a manifest from the imperative command and apply it. Switch the strategy to `Recreate`, which requires clearing the `RollingUpdate` settings. Update the image and check the template and rollout.

```bash
kd-deploy delete deployment webapp --wait=true --timeout=60s
manifest=$(kd-deploy create deployment recreate-demo --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 \
  --replicas=2 --dry-run=client -o yaml) &&
  kd-deploy apply -f - <<<"$manifest"
kd-deploy rollout status deployment/recreate-demo --timeout=90s
kd-deploy patch deployment recreate-demo --type=merge --patch \
  '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
kd-deploy set image deployment/recreate-demo "nginx=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e"
kd-deploy rollout status deployment/recreate-demo --timeout=90s
drill=$(kd-deploy get deployment recreate-demo -o \
  'jsonpath={.spec.strategy.type}{"|"}{.spec.template.spec.containers[0].image}{"|"}{.status.availableReplicas}') &&
  [[ $drill == "Recreate|nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e|2" ]] &&
  echo 'recreate-demo runs nginx 1.31.10 with the Recreate strategy and two available replicas.'
```

Expect `deployment.apps "webapp" deleted from deploy-lab namespace`, then the generated manifest to deploy: `deployment.apps/recreate-demo created` and `successfully rolled out`. After `patched`, `image updated` and a second `successfully rolled out`, expect `Recreate`, the second image and two available replicas.

The module's drill ends with `dlab delete deployment recreate-demo`; here that delete opens the next step. The check requires the deployment controller's `ScalingReplicaSet` event that scaled the old ReplicaSet from 2 straight to 0: `Recreate` stops every old Pod before it starts a new one, while a rolling update with these defaults steps the old ReplicaSet down one Pod at a time. It then reads the stored strategy, the cleared `rollingUpdate`, the image, the counts, the two ReplicaSets and the annotation `kubectl apply` records.

Discuss why you would schedule a downtime window for the replacement even though the final state looks healthy.

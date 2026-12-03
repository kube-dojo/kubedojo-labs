# Create a Deployment

Start three replicas of NGINX. Its default HTTP server gives both versions the same workload to run.

```bash
kd-deploy create deployment webapp --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=3
kd-deploy rollout status deployment/webapp --timeout=90s
available=$(kd-deploy get deployment webapp -o jsonpath='{.status.availableReplicas}') &&
  [[ $available == 3 ]] &&
  kd-deploy get deployment webapp
```

Expect `deployment.apps/webapp created`, `deployment "webapp" successfully rolled out` and three available replicas: `get deployment` shows READY `3/3`, UP-TO-DATE `3` and AVAILABLE `3`. The first rollout pulls the image from Docker Hub, which this lab did not verify on the hosted backend; if Pods stay in `ImagePullBackOff`, read `kd-deploy describe pods -l app=webapp`.

The check counts the Ready Pods labelled `app=webapp` and reads the Deployment's replicas, image and updated and available counts.

Ask which controller created the Pods before you read the next step.

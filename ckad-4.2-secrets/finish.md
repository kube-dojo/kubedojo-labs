# Review the evidence

You read a Secret's values in their stored base64 form and decoded, measured the byte a trailing newline adds, and proved inside containers that `secretKeyRef`, `envFrom`, a full Secret volume and a single projected key each deliver the value you expected. You also matched two broken references to the status and event that report them, and fixed the environment reference the way the task asked, by replacing the Pod.

## Learner check

The default CKAD rotation path is kubelet-native: change the Secret reference in the Pod template so the Deployment template hash changes and new Pods roll out.

Before you move on, explain why `kubectl set env deployment/app DB_SECRET_NAME=db-secret-v2` is not a generic Secret rotation fix, and which Pod template fields you would patch instead for a workload that uses `secretKeyRef` or a Secret volume.

Continue to [CKAD 4.3: Resource Requirements and Limits](https://killercoda.com/kubedojo/scenario/ckad-4.3-resources).

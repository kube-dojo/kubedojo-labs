# Prepare the report inputs

In `volumes-lab`, create these three resources.

- ConfigMap `report-config` with `mode=training` and `refresh_seconds=60`.
- Secret `report-token` with the dummy value `token=lab-token-123`.
- PVC `report-audit-pvc` requesting `1Gi` with `ReadWriteOnce` and the cluster's default StorageClass.

Inspect the claim's phase. With `WaitForFirstConsumer`, the claim can stay Pending until a Pod needs it. On a cluster with immediate binding, it can already be Bound.

## Hint

Use `kubectl create configmap` and `kubectl create secret generic` with `--from-literal`. Check the StorageClass with `kubectl get storageclass`.

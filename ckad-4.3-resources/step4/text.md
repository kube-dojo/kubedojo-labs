# Resize a running Pod in place

Raise the CPU request and limit of the running `burstable` Pod through its `resize` subresource, then confirm the change from the container's status. Then try two resizes the API server should refuse: one that would make the Pod Guaranteed, and one larger than the node. Predict the restart count after the first resize.

```bash
kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"80m"},"limits":{"cpu":"200m"}}}]}}' &&
  kd-res wait --namespace res-lab pod/burstable --timeout=90s \
    --for=jsonpath='{.status.containerStatuses[0].resources.limits.cpu}'=200m &&
  kd-res get pod burstable --namespace res-lab -o jsonpath='spec={.spec.containers[0].resources.limits.cpu} status={.status.containerStatuses[0].resources.limits.cpu} restarts={.status.containerStatuses[0].restartCount} qos={.status.qosClass}{"\n"}'
```

Expect `pod/burstable patched`, then `pod/burstable condition met` once the kubelet has applied the new CPU values to the running container, then `spec=200m status=200m restarts=0 qos=Burstable`. The container kept running: the default `resizePolicy` for CPU is `NotRequired`. If the wait times out, run `kd-res get pod burstable --namespace res-lab -o jsonpath='{.status.conditions}'` and look for a `PodResizePending` or `PodResizeInProgress` condition and its message.

Now the two refusals:

```bash
kd-must-fail 'Pod QOS Class may not change as a result of resizing' \
  kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"200m","memory":"64Mi"}}}]}}'
kd-must-fail "node didn't have enough allocatable resources" \
  kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"1000"},"limits":{"cpu":"1000"}}}]}}'
kd-res get pod burstable --namespace res-lab -o jsonpath='{.spec.containers[0].resources}{"\n"}'
```

Each refusal runs through `kd-must-fail`, which requires the message named below, so a refusal is the normal path; an `UNEXPECTED:` line means the API server accepted something it should have refused, or refused it for another reason, so stop and explain it. The first patch fails with an error that names the `Pod "burstable"` as invalid and contains `Pod QOS Class may not change as a result of resizing`, because requests equal to limits for both CPU and memory would make the Pod Guaranteed. The second fails with `Error from server (Forbidden)` and a message containing `node didn't have enough allocatable resources: cpu, requested: 1000000, allocatable:` followed by your node's allocatable CPU in millicores; the `PodResizeValidator` admission plugin compares the resized Pod's requests with the node. The last command still prints `{"limits":{"cpu":"200m","memory":"64Mi"},"requests":{"cpu":"80m","memory":"32Mi"}}`: neither refused patch changed the Pod.

The check reads the stored resources, the CPU limit in the container's status, the restart count and the QoS class, then repeats both refused resizes as server-side dry runs and requires the same messages. In-place resize became generally available in Kubernetes 1.35, and the node-capacity refusal comes from the 1.37 admission plugin the module names. A hosted cluster on an older version, or without that plugin, can refuse the resize subresource, accept the oversized resize and report it as infeasible in the Pod's conditions, or word the refusals differently.

Confirm the new CPU limit from `status`, not only from `spec`, with a restart count of 0, and explain which rule refused each of the two later patches.

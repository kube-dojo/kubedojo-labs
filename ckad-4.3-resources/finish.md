# Review the evidence

You predicted three QoS classes and read them from the API, including requests the API server copied from limits. You proved an OOM kill from `lastState.terminated.reason` rather than from a status column or an exit code, read the scheduler's `Insufficient cpu` message for a request no node can hold, resized a running container's CPU without a restart and confirmed it from the container's status, and matched each refused resize and each refused Pod to the rule or admission plugin that refused it.

## Check your understanding

- Why was `guaranteed` Guaranteed although its manifest had no `requests` block?
- Why can a Pod be Pending with `Insufficient cpu` on an idle node?
- Why did the quota count `defaulted` although `kubectl run` named no resources?

Continue to [CKAD 4.4: SecurityContexts](https://killercoda.com/kubedojo/scenario/ckad-4.4-securitycontext).

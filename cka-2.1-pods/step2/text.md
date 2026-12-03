# Read the readiness effect from the Pod's conditions

`web` is running but not ready. Read the conditions, prove that the readiness failure restarted nothing, then create the page the probe asks for and watch the Pod become ready. Predict the value of `restartCount` at the end.

```bash
kd-pod get pod webapp -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
msg=$(kd-pod get pod webapp -o jsonpath='{.status.conditions[?(@.type=="ContainersReady")].message}') &&
  if [[ $msg != 'containers with unready status: [web]' ]]; then
    echo "UNEXPECTED: ContainersReady message is '$msg'." >&2
    false
  else
    echo "Not ready because of: $msg"
  fi
kd-pod exec webapp -c web -- timeout 20 sh -c 'echo ok > /usr/share/nginx/html/ready.html'
kd-pod wait pod/webapp --for=condition=Ready --timeout=60s
kd-pod wait pod/webapp --for=jsonpath='{.status.containerStatuses[0].restartCount}'=0 --timeout=10s
kd-pod get pod webapp
```

Expect the condition list to show `PodReadyToStartContainers=True`, `Initialized=True`, `Ready=False ContainersNotReady`, `ContainersReady=False ContainersNotReady` and `PodScheduled=True` (the order of the lines may differ). The check prints `Not ready because of: containers with unready status: [web]`: the sidecar is not named, because it is ready. After the page exists, the next probe gets HTTP 200, `wait` prints `pod/webapp condition met` twice, and `get pod` shows READY `2/2`, STATUS `Running`, RESTARTS `0`. The readiness failures never restarted `web`; they only kept the Pod's `Ready` condition `False`. `kd-pod events --for pod/webapp` lists the `Unhealthy` readiness events with the 404, as a hint of what the kubelet saw.

The check reads the `Ready` condition, `web`'s ready flag and its `restartCount`, fetches `/ready.html` over the Pod's `localhost` from the sidecar, and reads the stored probe path.

Name the condition and the reason that kept the Pod out of service, and explain why `restartCount` stayed `0`.

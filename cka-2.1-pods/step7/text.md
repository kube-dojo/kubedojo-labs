# Drill B: a bad image tag, fixed in place

First remove Drill A's Pod, the delete that closes the module's Drill A. Then predict whether `set image` is allowed on a bare Pod.

```bash
kd-pod delete pod failing --timeout=60s
kd-pod run broken --image=nginx:1.30.8-does-not-exist
kd-pod wait pod/broken --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=ImagePullBackOff --timeout=90s
kd-pod get pod broken
kd-pod set image pod/broken broken=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
kd-pod wait pod/broken --for=condition=Ready --timeout=90s
kd-pod get pod broken
```

Expect `pod "failing" deleted from pod-lab namespace` and `pod/broken created`, then `condition met` once the waiting reason reaches `ImagePullBackOff` (it alternates with `ErrImagePull` between attempts), and `get pod` shows READY `0/1` with one of those two statuses. `kd-pod describe pod broken` shows the `Failed` pull events with the registry's answer. `set image` prints `pod/broken image updated`, because the image is one of the fields a Pod update may change, and the Pod becomes ready: `get pod` shows READY `1/1` and STATUS `Running`.

The pull failure comes from Docker Hub's answer for a tag that does not exist. This lab did not verify how the hosted backend reaches Docker Hub; a registry mirror or a blocked network changes the error text in the events, but not the waiting reason.

The module's drill ends with `podlab delete pod broken`; here that delete opens the next step. The check reads `broken`'s UID, `Ready` condition and image, and requires a kubelet `Failed` event for that same UID that failed to pull `nginx:1.30.8-does-not-exist`. A Pod deleted and recreated with the good image has a new UID and no such event.

Explain why `set image` worked when the environment patch in step 4 did not.

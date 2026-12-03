# Prove the sidecar reads the web container's log

Send one request over the Pod's `localhost` from the sidecar and one over the Pod network from a separate client Pod, then count both requests in the log file from inside the sidecar. Predict whether `kubectl logs webapp -c web` shows the requests.

```bash
kd-pod exec webapp -c log-reader -- timeout 20 wget -qO- http://127.0.0.1/
ip=$(kd-pod get pod webapp -o jsonpath='{.status.podIP}') &&
  [[ -n $ip ]] &&
  echo "webapp IP: $ip"
kd-pod run client --image=busybox:1.38.0@sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4 --restart=Never --command -- wget -qO- -T 10 "http://$ip/"
kd-pod wait pod/client --for=jsonpath='{.status.phase}'=Succeeded --timeout=90s
kd-pod logs client
kd-pod exec webapp -c web -- timeout 20 sh -c 'test -f /var/log/nginx/access.log && ! test -L /var/log/nginx/access.log && echo "access.log is a regular file"'
kd-pod exec webapp -c log-reader -- timeout 20 grep -c '"GET / HTTP/1.1" 200' /logs/access.log
kd-pod delete pod client --timeout=60s
```

Expect the sidecar's request to print `Init complete`, the page `init-setup` wrote. Then `pod/client created`, and `condition met` when the client Pod reaches `Succeeded`, which means its `wget` exited `0`; `logs client` prints `Init complete` again. The `web` container reports `access.log is a regular file`: the `emptyDir` mounted over `/var/log/nginx` hid the image's links to standard output. The `grep -c` in the sidecar prints `2`, one line per request, and exits non-zero if it finds none. The probe requests are in the same file with the path `/ready.html`, so they do not match. Finally `pod "client" deleted from pod-lab namespace`. `kd-pod logs webapp -c log-reader --tail=5` shows the same lines as `tail` printed them, a hint only; `kd-pod logs webapp -c web` shows nginx's startup messages but no request lines, because nginx now writes them to the file.

The client request crosses the backend's CNI, which this lab did not verify; a network policy or CNI difference there can stop it where the module's kind cluster lets it through.

The check reads `/logs/access.log` inside the sidecar and requires a `GET /` answered `200` from `127.0.0.1` and another from a Pod address, then checks inside `web` that `access.log` is a regular file.

Name the network path each of the two requests tested, and explain why the web container's own logs no longer show the requests.

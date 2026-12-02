## EndpointSlices: Readiness, Empty Slices, Manual Slices, Legacy Endpoints and Headless DNS

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [Endpoints and EndpointSlices module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.2-endpoints/).

EndpointSlices are the discovery API behind every Service: kube-proxy and CoreDNS read them, and each endpoint carries `ready`, `serving` and `terminating` conditions. The v1 Endpoints API is deprecated since Kubernetes 1.33 and remains only for compatibility. You build the endpoint chain and break it in the ways the module describes.

### What the setup created

- The namespace `endpoints-lab`. Every command names it with `-n endpoints-lab`.
- The Deployment `web`: three `nginx:1.30` replicas with a readiness probe that passes while the file `/tmp/drain` does **not** exist in the container. It runs every 2 seconds, so creating that file takes a Pod out of the routable set within seconds without restarting anything.
- The Pod `client`, running `busybox:1.36`, a minimal client with `wget` and `nslookup`.
- Four helpers in `/usr/local/bin`. Controllers, probes, kube-proxy and CoreDNS apply changes after your command returns, so the steps wait for a result instead of reading once:
  - `kd-wait <expected output> <command...>` runs the command every 2 seconds for about a minute and passes only when it exits 0 and its output equals the expected text exactly. A failing command never passes, even when the expected text is empty.
  - `kd-count <command...>` prints how many words the command's output has, for example how many addresses a JSONPath query returns. It fails when the command fails, so an error never counts as zero.
  - `kd-title <service>` fetches the Service's page from `client` and prints its `<title>` line; a refused or timed-out request prints nothing and fails.
  - `kd-dns-count <service>` counts the Pod addresses `nslookup` returns for the Service's full name. It ignores `nslookup`'s exit status, which is not reliable in BusyBox, but fails when `kubectl exec` prints nothing.

### About the cluster version

The module describes Kubernetes 1.37. Killercoda chooses this environment's version; `kubectl version` shows it. On a cluster older than 1.33, `kubectl get endpoints` prints no deprecation warning; everything else in this lab behaves the same on any recent version.

`kubectl` is configured, and `k` is an alias for it. Allow about **30 minutes**.

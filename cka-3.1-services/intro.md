## Services: ClusterIP, NodePort, Headless, ExternalName, Traffic Policy and LoadBalancer

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [Services module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.1-services/).

You build every Service type against one small nginx workload and prove each layer with evidence: the Service object, its selector, its EndpointSlices, a DNS lookup, a node port and the traffic policy.

### What the setup created

- The namespace `services-lab`. Every command in this lab names it with `-n services-lab`.
- The Deployment `web`: two `nginx:1.30` replicas whose container port 80 is **named** `http`. nginx serves a page whose `<title>Welcome to nginx!</title>` line proves a request reached a backend.
- The Pod `client`, running `busybox:1.36`, which provides `wget` and `nslookup` inside the cluster.
- Three helpers in `/usr/local/bin`:
  - `kd-wait-ready <service> <count>` reads the Service's EndpointSlices every 2 seconds for about a minute and prints `PASS` only when the `kubectl` call succeeded and exactly `<count>` endpoints are ready. A failing `kubectl` call never counts as zero.
  - `kd-title <url>` fetches the URL from `client` and prints the page title. It retries for about 30 seconds, because kube-proxy programs a new Service shortly after the API accepts it.
  - `kd-lookup <name>` runs `nslookup` in `client`, prints its output and then `answers: N`, the number of addresses returned. It ignores `nslookup`'s exit status, which is not a reliable success signal in BusyBox.

### About the cluster version

The module describes Kubernetes 1.37. This environment's Kubernetes version is chosen by Killercoda; `kubectl version` shows it. The commands in this lab work on any recent version, and each step says where a 1.37 detail (such as the ServiceCIDR and IPAddress objects, or kubectl's deletion message) can look different on an older one.

The module's own exercise runs on a two-node kind cluster. This cluster has one node, so the traffic-policy step explains the cross-node result instead of reproducing it.

`kubectl` is configured, and `k` is an alias for it. Allow about **40 minutes**.

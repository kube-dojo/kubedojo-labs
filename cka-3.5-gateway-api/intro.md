## Gateway API: Install a Controller, Program a Gateway, Route, Split and Grant

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [Gateway API module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.5-gateway-api/).

Gateway API splits what one Ingress object used to hold into roles: a **GatewayClass** names the controller, a **Gateway** owned by the platform team defines listeners, and **HTTPRoutes** owned by application teams attach to it. You install a real, conformant controller and prove every link from object status and from live requests: an accepted class, a Gateway that gets no address and then one that does, a route the listener refuses until its namespace is admitted, path and header matches, a weighted split, and a cross-namespace backend refused until its namespace grants it.

The controller is **Envoy Gateway `v1.10.0`**, used as an illustrative example: it is conformant and ships as one release file that bundles the Gateway API CRDs it was built against. Any conformant controller would teach the same status model.

### What the setup created

- The namespaces `infra` (for the Gateway), `team-a` and `team-b`. Every command names its namespace with `-n`. Setup does **not** label `team-a`: that is part of step 3.
- Four backends, each a Deployment and a Service on port 80 that answers every request with its own name: `web`, `api-v1` and `api-v2` in `team-a`, and `catalog` in `team-b`. They run `nginx:1.30`, whose image fills `/etc/nginx/templates/*.template` files from the container's environment at start-up, so one small template in the ConfigMap `echo-template` makes each backend print its name.
- The Pod `client` in `team-a`, running `curlimages/curl:8.23.0`: `curl` sets the `Host` header, extra headers and a status-code readout in one command.
- Nothing from Gateway API: no CRDs, no controller, no GatewayClass. Step 1 reads what the cluster already has and installs them.
- Four helpers in `/usr/local/bin`. The controller programs Envoy shortly after the API accepts a change, so the steps wait for a result instead of reading once:
  - `kd-wait <expected output> <command...>` runs the command every 2 seconds for about a minute and passes only when it exits 0 and prints exactly the expected text.
  - `kd-route <namespace> <route> <condition> <status> <reason>` reads one condition of the HTTPRoute's first parent every 2 seconds for about a minute and prints `PASS ...` only when `kubectl` succeeds and shows exactly that status and reason.
  - `kd-curl <host> <path> [curl arguments]` sends one request from `client` to the address of Gateway `infra/web-gw` with that `Host` header and prints the body followed by the status code in brackets, such as `web [200]`.
  - `kd-http '<expected output>' <host> <path> [curl arguments]` repeats `kd-curl` every 2 seconds for about 30 seconds and prints `PASS ...` only when `curl` exits 0 and the output matches exactly.

A `FAIL:` line from a helper means the cluster disagrees with the expected result: stop and explain it before you continue.

### About the cluster

The module runs this exercise on a kind v0.33.0 cluster with Kubernetes 1.37, which installs no Gateway API and has no load-balancer controller. Killercoda chooses this environment's Kubernetes version and add-ons, and this lab has **not** verified them: `kubectl version` shows the version, and step 1 shows whether Gateway API is already installed. Envoy Gateway `v1.10.0` is tested on Kubernetes 1.34 to 1.37. Each step says where this environment can differ from the module's kind cluster.

The lab downloads the Envoy Gateway release file from GitHub and pulls images from Docker Hub, so it needs internet access.

`kubectl` is configured, and `k` is an alias for it. Allow about **40 minutes**.

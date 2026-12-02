## CNI: Identify the Plugin, Read the Address Plan and Prove Every Path

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [CNI module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.7-cni/).

The CNI plugin gives every Pod its interface and address; kube-proxy turns Service addresses into Pod addresses; CoreDNS turns names into Service addresses. You identify the plugin from both the API and the node, read the address plan from the objects that hold it, and prove each path with a check whose exit status decides the result. Nothing here assumes which plugin or kube-proxy mode this cluster runs: every step reads it.

### What the setup created

- The namespace `cni-lab`. Every command names it with `-n cni-lab`.
- The ConfigMap `cni-facts` in `cni-lab`, still without data. Steps 1, 2 and 5 ask you to record what you found in it; the checks derive the true value from the cluster and the node and compare.
- Two helpers in `/usr/local/bin`, the same ones the module defines:
  - `kd-ok <command...>` runs the command and prints `PASS: ...` only when it exits 0, otherwise `FAIL (exit N): ...` and fails, so a failed `kubectl` call never looks like a passed test.
  - `kd-retry <command...>` repeats the command every 2 seconds for about 30 seconds until it exits 0, for state a controller applies after your command returns, and then reports the last attempt through `kd-ok`.

### About the cluster

The module runs a two-node kind cluster with Kubernetes 1.37, kindnet and kube-proxy in `iptables` mode. This environment has **one node**, and Killercoda chooses its Kubernetes version, CNI and kube-proxy mode; `kubectl version` shows the version. Each step says what the module's kind cluster shows and what can differ here. The node commands (`ls`, `cat`, `ip`, `iptables-save`) run in this terminal, which is on the node, so they use `sudo` where they need root.

`kubectl` is configured, and `k` is an alias for it. Allow about **35 minutes**.

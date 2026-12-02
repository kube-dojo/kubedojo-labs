## CoreDNS: Names, Records, DNS Policies and a Safe Corefile Change

Welcome to this hands-on lab from [KubeDojo](https://kube-dojo.github.io/), free and open-source cloud native education. It is the lab for the [DNS and CoreDNS module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.3-dns/).

You read the DNS components kubeadm installed, prove short-name, namespace-qualified and full lookups, same-name shadowing across namespaces, headless, SRV, Pod and ExternalName records, a `dnsPolicy: None` Pod, and one CoreDNS Corefile change that you restore and prove restored.

### What the setup created

- The namespaces `dns-lab` and `dns-other`, each with the same Deployment `web` (two replicas) and Service `web` (port `http` 80 to the container port `http`, 8080).
- In `dns-lab`: the headless Service `web-headless` for the same Pods, the ExternalName Service `api-alias` for `kubernetes.default.svc.cluster.local`, and the Pod `client`.
- Every Pod runs `registry.k8s.io/e2e-test-images/agnhost:2.39`, the image the Kubernetes DNS debugging guide uses: it carries BIND's `dig` and `nslookup` plus `curl`, so lookups follow the Pod's search list and `ndots` the way application resolvers do, and its `netexec` mode serves HTTP for the backends.
- A read-only record of this cluster's original Corefile, which the last step's check compares with.
- The helper `kd-coredns <first|every> <name> <expected answer> <seconds>`. It asks **each** Ready CoreDNS Pod directly, by its own Pod IP, and repeats every 5 seconds until at least one (`first`) or all (`every`) of them give the expected answer, or the time runs out. Step 5 explains why a lookup through the `kube-dns` Service cannot prove that every replica changed.

### About the cluster version

The module describes Kubernetes 1.37, whose kubeadm deploys CoreDNS `v1.14.6` with the Corefile shown in Step 1. Killercoda chooses this environment's version; `kubectl version` shows it. Read your own cluster's Corefile before you change it: a different kubeadm version or installer can show a different CoreDNS image or Corefile, and every step works from what the cluster actually runs.

`kubectl` is configured, and `k` is an alias for it. Allow about **45 minutes**.

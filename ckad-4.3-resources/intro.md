# Resource Requirements and Limits

Use the cluster that Killercoda provides for the hands-on exercise in [CKAD module 4.3](https://kube-dojo.github.io/k8s/ckad/part4-environment/module-4.3-resources/). The lab prepares two namespaces: `res-lab` for the first four steps and `res-policy` for the last. The platform supplies and discards the cluster, so the module's kind Setup and Cleanup blocks have no step here.

Use `kd-res` wherever the module uses `reslab`. It runs `kubectl` with a time limit, and every step names its namespace with `--namespace`, as in the module. `kd-must-fail` plays the part of the module's `reslab_must_fail` and of its inline message test: it passes only when the command fails and its error contains the text you give it, and it prints `UNEXPECTED:` with the command's output otherwise. `kd-res-events` prints the messages of one `res-lab` Pod's events with one reason and waits up to 30 seconds for the first one.

The module's expected results come from kind and Kubernetes 1.37 on a cgroup v2 node. This lab did not verify the hosted backend's Kubernetes version, its admission plugins, its LimitRange, ResourceQuota and Pod Security defaults, its CNI, its cgroup version, its node count and allocatable CPU, or whether it encrypts Secrets at rest; no step uses a Secret. The lab creates its own namespaces, so a default policy in other namespaces does not apply, but an admission plugin can still change or refuse a Pod. The steps that depend on these facts say where the module's results can differ. Neither the module nor this lab uses `kubectl top`, because kind does not install Metrics Server.

Run the commands in order. Resolve an unexpected failure before running the next command.

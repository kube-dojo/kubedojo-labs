# SecurityContexts

Use the cluster that Killercoda provides for the hands-on exercise in [CKAD module 4.4](https://kube-dojo.github.io/k8s/ckad/part4-environment/module-4.4-securitycontext/). The lab prepares two namespaces. The platform supplies and discards the cluster.

The hosted Kubernetes version, admission plugins, Pod Security defaults and CNI are unverified. The module's expected results use kind and Kubernetes 1.37. The hosted container runtime can report different defaults or omit process identity from Pod status. Each step points out the relevant differences.

Use `kd-sc` wherever the module uses `sclab`. It runs `kubectl` against the lab's supplied context with a time limit. The `sc-lab` namespace is labeled `privileged` for the root and capability exercises. The lab restricts `sc-restricted` in the last step. Other admission policies can still refuse a request.

Run the commands in order. Resolve an unexpected failure before running the next command.

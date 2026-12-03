# Pods

Use the cluster that Killercoda provides for the hands-on exercise in [CKA module 2.1](https://kube-dojo.github.io/k8s/cka/part2-workloads-scheduling/module-2.1-pods/). The lab prepares the `pod-lab` namespace. The platform supplies and discards the cluster, so the module's kind Setup and Cleanup blocks have no step here.

Use `kd-pod` wherever the module uses `podlab`. It runs `kubectl` in the `pod-lab` namespace with a time limit. `kd-must-fail` plays the part of the module's `podlab_must_fail`: it passes only when the command fails and its error contains the text you give it, and it prints `UNEXPECTED:` with the command's output otherwise. The module keeps the two images in `PODLAB_NGINX` and `PODLAB_BUSYBOX`; this lab writes the same references, pinned by tag and digest, into each command: `nginx:1.30.8` and `busybox:1.38.0`.

The module's expected results come from kind and Kubernetes 1.37. This lab did not verify the hosted backend's Kubernetes version, its admission plugins, its Pod Security and LimitRange defaults, its CNI, its container runtime, or whether its nodes can pull from Docker Hub. Native sidecars (`restartPolicy: Always` on an init container) and the `sleep` `preStop` action need a recent Kubernetes release. The steps that depend on these facts say where the module's results can differ.

Each task block in the module chains its commands with `&&`. Here each command is a separate line: run them in order, and resolve an unexpected failure or an `UNEXPECTED:` line before running the next command. Log lines are hints; every claim is proved from the Pod's status or from a command run in a container.

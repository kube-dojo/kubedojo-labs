# Secrets

Use the cluster that Killercoda provides for the hands-on exercise in [CKAD module 4.2](https://kube-dojo.github.io/k8s/ckad/part4-environment/module-4.2-secrets/). The lab prepares the `secret-lab` namespace. The platform supplies and discards the cluster, so the module's kind Setup and Cleanup blocks have no step here. Every value is a placeholder.

Use `kd-sec` wherever the module uses `seclab`. It runs `kubectl` in the `secret-lab` namespace with a time limit. `kd-must-fail` plays the part of the module's `seclab_must_fail`: it passes only when the command fails and its error contains the text you give it, and it prints `UNEXPECTED:` with the command's output otherwise. `kd-sec-events` prints the messages of one Pod's events with one reason and waits up to 30 seconds for the first one, because the kubelet records events a moment after it acts.

The module's expected results come from kind and Kubernetes 1.37. This lab did not verify the hosted backend's Kubernetes version, its admission plugins, its LimitRange, ResourceQuota and Pod Security defaults, its CNI, or whether it encrypts Secrets at rest. No step depends on encryption at rest. The steps that depend on the other facts say where the module's results can differ.

Run the commands in order. Resolve an unexpected failure before running the next command.

# Deployments

Use the cluster that Killercoda provides for the hands-on exercise in [CKA module 2.2](https://kube-dojo.github.io/k8s/cka/part2-workloads-scheduling/module-2.2-deployments/). The lab prepares the `deploy-lab` namespace. The platform supplies and discards the cluster, so the module's kind Setup and Cleanup blocks have no step here.

Use `kd-deploy` wherever the module uses `dlab`. It runs `kubectl` in the `deploy-lab` namespace with a time limit. `kd-must-fail` plays the part of the module's `dlab_must_fail`: it passes only when the command fails and its error contains the text you give it, and it prints `UNEXPECTED:` with the command's output otherwise. The module keeps three image references in `DLAB_INITIAL_IMAGE`, `DLAB_UPDATE_IMAGE` and `DLAB_BAD_IMAGE`; this lab writes the same references into each command: `nginx:1.30.8` and `nginx:1.31.10`, pinned by tag and digest, and `registry.invalid/nginx:never-published`, which can never be pulled.

The module's rollout commands wait up to two minutes. Here they wait up to 90 seconds, which is enough for these small rollouts; a slower cluster can need the module's longer wait.

The module's expected results come from kind and Kubernetes 1.37. This lab did not verify the hosted backend's Kubernetes version, its admission plugins, its LimitRange, ResourceQuota and Pod Security defaults, its CNI, its node capacity, or whether its nodes can pull from Docker Hub. The steps that depend on these facts say where the module's results can differ.

Run the commands in order and keep one terminal: later commands in a step reuse the shell variables earlier ones set. Resolve an unexpected failure or an `UNEXPECTED:` line before running the next command.

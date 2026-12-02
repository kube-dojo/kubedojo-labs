# Custom Resource Definitions

You will extend the Kubernetes API with a namespaced `Website`, a schema-validated `Cache`, and a cluster-scoped `BackupPolicy`. You will inspect defaults, compare patch types, and see what happens to custom resources when their CRD is deleted.

The module uses kind with Kubernetes 1.37. The hosted Killercoda backend's Kubernetes version, admission plugins, Pod Security defaults, and CNI are unverified. This exercise runs through the API and starts no Pods, so it does not depend on Pod Security settings or a particular CNI. You need permission to manage the lab CRDs and custom resources. Use the cluster supplied for this scenario.

Wait for the setup message. Setup creates the `crd-lab` namespace and installs `cdlab`, which runs `kubectl` in that namespace. The backend supplies and discards the cluster.

[CKAD module 4.6](https://kube-dojo.github.io/k8s/ckad/part4-environment/module-4.6-crds/)

# ServiceAccounts

Follow a Pod's identity through ServiceAccount admission, token projection, authentication and authorization. Compare an authenticated 403 with a 200 after one namespaced grant, then run a Pod that needs no API credential.

The [CKAD 4.5 module](https://kube-dojo.github.io/k8s/ckad/part4-environment/module-4.5-serviceaccounts/) uses a kind Kubernetes 1.37 cluster. This scenario uses the cluster Killercoda supplies and resets. The hosted Kubernetes version, admission plugins, Pod Security defaults and CNI have not been verified. The API server's token audience and expiry settings and the terminal user's impersonation permissions are also unverified. The steps show where those settings can change the results.

The scenario prepares the `sa-lab` namespace. Work in that namespace throughout. Keep the mounted token in the Pod. The claim and request commands print selected claims and HTTP results without printing the credential.

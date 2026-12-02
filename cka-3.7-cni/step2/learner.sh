#!/bin/bash
# expect-exit: 0
# expect-output: ^\S+\s+\[10\.244\.\d+\.0/24\]\s+\d+\.\d+\.\d+\.\d+$
kubectl get nodes -o custom-columns='NAME:.metadata.name,PODCIDRS:.spec.podCIDRs,INTERNAL-IP:.status.addresses[?(@.type=="InternalIP")].address'

# expect-exit: 0
# expect-output: ^apiVersion: kubeadm\.k8s\.io/v1beta\d+$
# expect-output: ^\s*podSubnet: 10\.244\.0\.0/16$
# expect-output: ^\s*serviceSubnet: 10\.96\.0\.0/16$
KUBEADM_CFG=$(kubectl -n kube-system get configmap kubeadm-config -o jsonpath='{.data.ClusterConfiguration}') && grep -E '^apiVersion:|podSubnet:|serviceSubnet:' <<<"$KUBEADM_CFG"

# expect-exit: 0
# expect-output: ^--allocate-node-cidrs=true$
# expect-output: ^--cluster-cidr=10\.244\.0\.0/16$
# expect-output: ^--service-cluster-ip-range=10\.96\.0\.0/16$
KCM=$(kubectl -n kube-system get pods -l component=kube-controller-manager -o jsonpath='{.items[0].spec.containers[0].command}') && grep -oE -- '--(allocate-node-cidrs|cluster-cidr|service-cluster-ip-range)=[^"]*' <<<"$KCM"

# expect-exit: 0
# expect-output: ^kubernetes\s+10\.96\.0\.0/16\s
kubectl get servicecidrs

# expect-exit: 0
# expect-output: ^\S+$
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}') && echo "$NODE"

# expect-exit: 0
# expect-output: ^10\.244\.\d+\.0/24$
NODE_CIDRS=$(kubectl get node "$NODE" -o jsonpath='{.spec.podCIDRs[*]}') && echo "${NODE_CIDRS:-none}"

# expect-exit: 0
# expect-output: ^10\.96\.0\.0/16$
SVC_CIDRS=$(kubectl get servicecidr kubernetes -o jsonpath='{.spec.cidrs[*]}') && [ -n "$SVC_CIDRS" ] && echo "$SVC_CIDRS"

# expect-exit: 0
# expect-output: ^configmap/cni-facts patched$
kubectl -n cni-lab patch configmap cni-facts --type=merge -p "{\"data\":{\"nodePodCIDRs\":\"${NODE_CIDRS:-none}\",\"serviceCIDRs\":\"$SVC_CIDRS\"}}"

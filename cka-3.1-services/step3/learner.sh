#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-np exposed$
kubectl -n services-lab expose deployment web --type=NodePort --name=web-np --port=80 --target-port=http

# expect-exit: 0
# expect-output: ^web-np\s+NodePort\s+\S+\s+<none>\s+80:(3008[6-9]|3009\d|30[1-9]\d\d|3[12]\d{3})/TCP\s
kubectl -n services-lab get svc web-np

# expect-exit: 0
# expect-output: ^service/web-np patched$
kubectl -n services-lab patch svc web-np --type=json -p '[{"op":"replace","path":"/spec/ports/0/nodePort","value":30080}]'

# expect-exit: 0
# expect-output: ^web-np\s+NodePort\s+\S+\s+<none>\s+80:30080/TCP\s
kubectl -n services-lab get svc web-np

# expect-exit: 0
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

# expect-exit: 0
# expect-output: ^node address: \d+\.\d+\.\d+\.\d+$
echo "node address: $NODE_IP"

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title "http://$NODE_IP:30080"

# expect-exit: 0
# expect-output: ^ext=Cluster int=Cluster$
kubectl -n services-lab get svc web-np -o jsonpath='ext={.spec.externalTrafficPolicy} int={.spec.internalTrafficPolicy}{"\n"}'

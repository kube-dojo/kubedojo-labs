#!/bin/bash
# expect-exit: 0
# expect-output: ^trace-svc-\S+\s+IPv4\s+80\s+10\.244\.\d+\.\d+,10\.244\.\d+\.\d+\s
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc

# expect-exit: 0
# expect-output: \A10\.244\.\d+\.\d+ ready=true trace-backend-\S+\n10\.244\.\d+\.\d+ ready=true trace-backend-\S+\n\Z
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{" ready="}{.conditions.ready}{" "}{.targetRef.name}{"\n"}{end}'

# expect-exit: 0
# expect-output: (?:^trace-backend-\S+\s+1/1\s+Running\s+0\s+\S+\s+10\.244\.\d+\.\d+\s.*\n(?:.*\n)*?){2}
kubectl -n trace-lab get pods -l app=trace-backend -o wide

# expect-exit: 0
# expect-output: ^endpoint for direct tests: 10\.244\.\d+\.\d+$
EP_IP=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc -o jsonpath='{.items[0].endpoints[0].addresses[0]}') && [ -n "$EP_IP" ] && echo "endpoint for direct tests: $EP_IP"

# expect-exit: 0
# expect-output: ^Warning: v1 Endpoints is deprecated in v1\.33\+; use discovery\.k8s\.io/v1 EndpointSlice$
# expect-output: ^trace-svc\s+10\.244\.\d+\.\d+:80,10\.244\.\d+\.\d+:80\s
kubectl -n trace-lab get endpoints trace-svc

#!/bin/bash
# expect-exit: 0
# expect-output: ^service/broken created$
kubectl -n endpoints-lab create service clusterip broken --tcp=80:80

# expect-exit: 0
# expect-output: ^PASS: IPv4$
kd-wait IPv4 kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken -o jsonpath='{.items[*].addressType}'

# expect-exit: 0
# expect-output: ^PASS: $
kd-wait '' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken \
  -o jsonpath='{.items[*].endpoints[*].addresses[*]}'

# expect-exit: 0
# expect-output: ^broken-\S+\s+IPv4\s+<unset>\s+<unset>\s
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken

# expect-exit: 0
# expect-output: ^\{"app":"broken"\}$
kubectl -n endpoints-lab get svc broken -o jsonpath='{.spec.selector}{"\n"}'

# expect-exit: 0
# expect-output: ^No resources found in endpoints-lab namespace\.$
kubectl -n endpoints-lab get pods -l app=broken

# expect-exit: 0
# expect-output: ^web-\S+\s+1/1\s+Running\s.*\sapp=web,pod-template-hash=
kubectl -n endpoints-lab get pods --show-labels

# expect-exit: 0
# expect-output: ^service/broken selector updated$
kubectl -n endpoints-lab set selector service broken app=web

# expect-exit: 0
# expect-output: ^PASS: true true true$
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

# expect-exit: 0
# expect-output: ^broken-\S+\s+IPv4\s+80\s+\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+\s
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=broken

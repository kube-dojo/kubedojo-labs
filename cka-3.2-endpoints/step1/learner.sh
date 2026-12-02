#!/bin/bash
# expect-exit: 0
# expect-output: ^\["sh","-c","test ! -e /tmp/drain"\]$
kubectl -n endpoints-lab get deployment web -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.exec.command}{"\n"}'

# expect-exit: 0
# expect-output: ^service/web exposed$
kubectl -n endpoints-lab expose deployment web --port=80

# expect-exit: 0
# expect-output: ^PASS: true true true$
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'

# expect-exit: 0
# expect-output: ^PASS: 3$
kd-wait 3 kd-count kubectl -n endpoints-lab get endpoints web -o jsonpath='{.subsets[*].addresses[*].ip}'

# expect-exit: 0
# expect-output: ^web-\S+\s+IPv4\s+80\s+\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+,\d+\.\d+\.\d+\.\d+\s
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web

# expect-exit: 0
# expect-output: ^endpointslice-controller\.k8s\.io IPv4 80$
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*]}{.metadata.labels.endpointslice\.kubernetes\.io/managed-by} {.addressType} {.ports[*].port}{"\n"}{end}'

# expect-exit: 0
# expect-output: \A(web-\S+ ready=true serving=true terminating=false zone=\n){3}\Z
kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{range .items[*].endpoints[*]}{.targetRef.name} ready={.conditions.ready} serving={.conditions.serving} terminating={.conditions.terminating} zone={.zone}{"\n"}{end}'

# expect-exit: 0
# expect-output: ^Warning: v1 Endpoints is deprecated in v1\.33\+; use discovery\.k8s\.io/v1 EndpointSlice$
# expect-output: ^web\s+\d+\.\d+\.\d+\.\d+:80,\d+\.\d+\.\d+\.\d+:80,\d+\.\d+\.\d+\.\d+:80\s
kubectl -n endpoints-lab get endpoints web

# expect-exit: 0
# expect-output: ^PASS: <title>Welcome to nginx!</title>$
kd-wait '<title>Welcome to nginx!</title>' kd-title web

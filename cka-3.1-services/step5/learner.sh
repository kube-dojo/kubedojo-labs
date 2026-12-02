#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-alias created$
kubectl -n services-lab create service externalname web-alias --external-name=web.services-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^web-alias\s+ExternalName\s+<none>\s+web\.services-lab\.svc\.cluster\.local\s+<none>\s
kubectl -n services-lab get svc web-alias

# expect-exit: 0
# expect-output: ^No resources found in services-lab namespace\.$
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web-alias

# expect-exit: 0
# expect-output: canonical name = web\.services-lab\.svc\.cluster\.local
kd-lookup web-alias.services-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title http://web-alias

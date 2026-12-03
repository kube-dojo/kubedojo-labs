#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/burstable patched$
# expect-output: ^pod/burstable condition met$
# expect-output: ^spec=200m status=200m restarts=0 qos=Burstable$
kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"80m"},"limits":{"cpu":"200m"}}}]}}' &&
  kd-res wait --namespace res-lab pod/burstable --timeout=90s \
    --for=jsonpath='{.status.containerStatuses[0].resources.limits.cpu}'=200m &&
  kd-res get pod burstable --namespace res-lab -o jsonpath='spec={.spec.containers[0].resources.limits.cpu} status={.status.containerStatuses[0].resources.limits.cpu} restarts={.status.containerStatuses[0].restartCount} qos={.status.qosClass}{"\n"}'

# expect-exit: 0
# expect-output: ^Failed as expected: .*Pod "burstable" is invalid
# expect-output: Pod QOS Class may not change as a result of resizing
kd-must-fail 'Pod QOS Class may not change as a result of resizing' \
  kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"200m","memory":"64Mi"}}}]}}'

# expect-exit: 0
# expect-output: ^Failed as expected: Error from server \(Forbidden\): .*node didn't have enough allocatable resources: cpu, requested: 1000000, allocatable: [0-9]+
kd-must-fail "node didn't have enough allocatable resources" \
  kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"1000"},"limits":{"cpu":"1000"}}}]}}'

# expect-exit: 0
# expect-output: \A\{"limits":\{"cpu":"200m","memory":"64Mi"\},"requests":\{"cpu":"80m","memory":"32Mi"\}\}\n\Z
kd-res get pod burstable --namespace res-lab -o jsonpath='{.spec.containers[0].resources}{"\n"}'

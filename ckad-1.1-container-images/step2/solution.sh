#!/bin/bash
set -euo pipefail
digest=sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8
for image in nginx nginx:alpine "nginx@$digest" "nginx:latest@$digest"; do
  kubectl run preview -n images-lab --image="$image" --dry-run=server \
    -o jsonpath='{.spec.containers[0].image}{" "}{.spec.containers[0].imagePullPolicy}{"\n"}'
done > "$HOME/pull-defaults.txt"

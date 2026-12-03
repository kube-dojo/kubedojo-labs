#!/bin/bash
set -euo pipefail
# The unpullable image and change cause, but the default 600-second deadline is kept.
kd-deploy patch deployment webapp --type=strategic --patch \
  '{"metadata":{"annotations":{"kubernetes.io/change-cause":"Intentionally unpullable image"}},"spec":{"template":{"spec":{"containers":[{"name":"nginx","image":"registry.invalid/nginx:never-published"}]}}}}'
# Wait past the 25 seconds the task sets, so only the missing deadline remains.
sleep 35

#!/bin/bash
set -euo pipefail
USER_HOME=$HOME
if id ubuntu &>/dev/null; then USER_HOME=/home/ubuntu; fi
test -s "$USER_HOME/pull-defaults.txt"
cmp "$USER_HOME/pull-defaults.txt" - <<'EXPECTED'
nginx Always
nginx:alpine IfNotPresent
nginx@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8 IfNotPresent
nginx:latest@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8 Always
EXPECTED
echo "PASS"

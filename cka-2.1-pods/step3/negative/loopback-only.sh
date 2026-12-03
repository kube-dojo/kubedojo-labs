#!/bin/bash
set -euo pipefail
# Only the localhost request is sent; no client Pod tests the Pod network.
kd-pod exec webapp -c log-reader -- timeout 20 wget -qO- http://127.0.0.1/

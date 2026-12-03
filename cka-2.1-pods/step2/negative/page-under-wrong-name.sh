#!/bin/bash
set -euo pipefail
# The page is written, but not at the path the probe asks for, so web stays unready.
kd-pod exec webapp -c web -- timeout 20 sh -c 'echo ok > /usr/share/nginx/html/readyz.html'
# Give the probe (every 2 seconds) several chances to see the wrong page.
sleep 6

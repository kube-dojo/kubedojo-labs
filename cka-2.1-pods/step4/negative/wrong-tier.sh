#!/bin/bash
set -euo pipefail
# A label is added, but with the wrong value.
kd-pod label pod webapp tier=backend

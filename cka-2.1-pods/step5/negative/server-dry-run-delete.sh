#!/bin/bash
set -euo pipefail
# The deletion runs only as a server-side dry run, so webapp is kept.
kd-pod delete pod webapp --dry-run=server --wait=false

#!/bin/bash
set -euo pipefail
cdlab delete crd backuppolicies.drill.example.com --timeout=90s
cdlab discovery drill.example.com ''
